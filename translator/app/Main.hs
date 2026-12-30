module Main where

import CoD.Sources
import qualified Data.Map.Strict as Map
import System.Environment (getArgs)
import System.Exit (die)

main :: IO ()
main = do
  args <- getArgs
  case args of
    ["sources", root, entry] -> do
      files <- discover root entry
      mapM_ (putStrLn . physical "") (Map.keys files)
    _ -> die "usage: cod-seed-translator sources PROJECT ENTRY"
