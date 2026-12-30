module Main where

import CoD.Sources
import CoD.Resolve (translate)
import CoD.Cpp (render)
import qualified Data.Map.Strict as Map
import System.Directory (createDirectory, createDirectoryIfMissing)
import System.Environment (getArgs)
import System.Exit (die)
import System.FilePath (takeDirectory, (</>))
import System.IO (hSetEncoding, stderr, utf8)

main :: IO ()
main = do
  hSetEncoding stderr utf8
  args <- getArgs
  case args of
    ["sources", root, entry] -> do
      files <- discover root entry
      mapM_ (putStrLn . physical "") (Map.keys files)
    ["cpp", root, entry, output] -> do
      files <- discover root entry
      units <- either die pure (translate files)
      -- A failed translation must not mix a partial set with a prior build.
      createDirectory output
      mapM_ (write output) (render units)
    _ -> die "usage: cod-seed-translator sources PROJECT ENTRY | cpp PROJECT ENTRY NEW_DIRECTORY"
  where
    write root (path, content) = do
      let dest = root </> path
      createDirectoryIfMissing True (takeDirectory dest)
      writeFile dest content
