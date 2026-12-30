{-# LANGUAGE DeriveAnyClass #-}
-- Resolve source requests before interpreting bodies. The key below
-- identifies a revision within this read, never a module world.
module CoD.Sources where

import CoD.Header
import Control.DeepSeq (NFData)
import GHC.Generics (Generic)
import Control.Exception (catchJust)
import Control.Monad (unless, when)
import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.List (stripPrefix)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import qualified Data.Text as T
import Data.Text.Encoding (decodeUtf8, decodeUtf8')
import System.FilePath ((</>), takeFileName, takeExtension)
import System.IO.Error (isDoesNotExistError)
import System.Posix.Files (getFileStatus, getSymbolicLinkStatus, isRegularFile, isSymbolicLink)
import Text.Megaparsec (errorBundlePretty, parse)

data Root = Project | Bundled deriving (Eq, Ord, Show, Generic, NFData)
data Source = Source Root FilePath deriving (Eq, Ord, Show, Generic, NFData)
data Provider = File Source | Catalog ByteString deriving Show
data Revision = Revision
  { original :: ByteString
  , syntax :: Header (Request, Provider)
  } deriving Show

type Closure = Map Source Revision

physical :: FilePath -> Source -> FilePath
physical root (Source Project file) = root </> file
physical root (Source Bundled file) = root </> "bundled" </> file

builtin :: FilePath -> Bool
builtin path = path `elem`
  [ "cod/operators/__modu__.cod", "cod/operators/Vocabulary.cod"
  , "cod/lang/__modu__.cod", "ordering/Scalar.cod"
  , "os/__modu__.cod", "runtime/__modu__.cod"
  ]

-- A directory, dangling link or failed probe cannot select a fallback.
present :: FilePath -> IO Bool
present path = do
  entry <- catchJust missing (Just <$> getSymbolicLinkStatus path) (const (pure Nothing))
  case entry of
    Nothing -> pure False
    Just st -> do
      target <- if isSymbolicLink st then getFileStatus path else pure st
      unless (isRegularFile target) (fail ("expected a regular source: " ++ path))
      pure True
  where
    missing e | isDoesNotExistError e = Just ()
              | otherwise = Nothing

components :: FilePath -> [FilePath]
components = map T.unpack . T.splitOn "/" . T.pack

valid :: [FilePath] -> Bool
valid = all (`notElem` ["", ".", ".."])

-- Only leading parents after ./ are meaningful. Resolve against the
-- requester's logical directory before probing either physical root.
library :: FilePath -> FilePath -> IO (Bool, FilePath)
library caller path = do
  let directory = init (components caller)
      (relative, base, rest) = case stripPrefix "./" path of
        Nothing -> (False, [], components path)
        Just local -> (True, directory, components local)
      (parents, names) = span (== "..") rest
      keep = length base - length parents
  when (keep < 0 || null names || not (valid names) || last names == "__main__.cod")
    (fail ("invalid library path in " ++ caller ++ ": " ++ path))
  let name = foldr1 (</>) (take keep base ++ names)
  pure (relative, if takeExtension name == ".cod" then name else name </> "__modu__.cod")

resolve :: FilePath -> Source -> Request -> IO (Request, Provider)
resolve root caller@(Source origin file) written@(Request _ (Written site bytes) _)
  | "std:" `B.isPrefixOf` bytes = pure (written, Catalog bytes)
  | otherwise = do
      (relative, name) <- library file (T.unpack (decodeUtf8 bytes))
      let project = Source Project name
          bundled = Source Bundled name
          exists = present . physical root
          problem reason = fail (show caller ++ " " ++ show site ++ ": " ++ reason ++ name)
      -- Check this request even if another spelling already led to
      -- one of the candidate files. Relative access grants no priority.
      target <- if relative
        then do
          when (origin == Bundled && builtin file /= builtin name)
            (problem "relative request crosses builtin boundary: ")
          when (origin == Project && builtin name)
            (problem "relative project request for builtin: ")
          pure (Source origin name)
        else do
          local <- exists project
          distributed <- exists bundled
          case (local, distributed) of
            (True, _) | builtin name -> problem "project conflicts with builtin: "
            (True, True) -> problem "conflicting providers: "
            (False, False) -> problem "no source for "
            (True, False) -> pure project
            (False, True) -> pure bundled
      pure (written, File target)

discover :: FilePath -> FilePath -> IO Closure
discover root entry = do
  unless (valid (components entry) && takeFileName entry == "__main__.cod")
    (fail "expected a project-relative __main__.cod")
  visit Map.empty [Source Project entry]
  where
    visit done [] = pure done
    visit done (key:rest)
      | Map.member key done = visit done rest
      | otherwise = do
          let path = physical root key
          available <- present path
          unless available (fail ("missing source: " ++ path))
          bytes <- B.readFile path
          case decodeUtf8' bytes of
            Left err -> fail (path ++ ": " ++ show err)
            Right _ -> pure ()
          tree <- either (fail . errorBundlePretty) pure (parse header path bytes)
          edges <- traverse (resolve root key) (requests tree)
          let next = [src | (_, File src) <- edges]
          visit (Map.insert key (Revision bytes (tree { requests = edges })) done) (next ++ rest)
