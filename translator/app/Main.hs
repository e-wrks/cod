module Main where

import CoD.Sources
import CoD.Resolve (translate)
import CoD.Cpp (render)
import qualified Data.Map.Strict as Map
import System.Environment (getArgs)
import System.Exit (die)
import System.IO (hSetEncoding, stderr, utf8)

main :: IO ()
main = do
  hSetEncoding stderr utf8
  args <- getArgs
  case args of
    ["sources", root, entry] -> do
      files <- discover root entry
      mapM_ (putStrLn . physical "") (Map.keys files)
    ["cpp", root, entry] -> do
      files <- discover root entry
      either die (putStr . render) (translate files)
    _ -> die "usage: cod-seed-translator (sources|cpp) PROJECT ENTRY"
