-- Direct parent composition precedes C3. Every selected list is one
-- ordered input, even if another input shares some of its parents.
module CoD.Parents (Inputs, add, combine, ancestry) where

import CoD.Header (Site)
import Data.List (find)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set

type Inputs h = Map h [(Site, [h])]

add :: Ord h => Site -> h -> [h] -> Inputs h -> Inputs h
add _ _ [] inputs = inputs
add site key parents inputs = Map.insertWith (flip (++)) key [(site, parents)] inputs

ancestry :: Ord h => Map h [h] -> h -> Set h
ancestry graph root = visit Set.empty [root]
  where
    visit seen [] = seen
    visit seen (key:rest) =
      let next = Set.difference (Set.fromList (Map.findWithDefault [] key graph)) seen
      in visit (Set.union seen next) (Set.toList next ++ rest)

combine :: Ord h => Inputs h -> Either String (Map h [h])
combine inputs = Map.traverseWithKey order inputs
  where
    graph = fmap (concatMap snd) inputs
    above = Map.mapWithKey (\key _ -> ancestry graph key) inputs
    ancestors key = Map.findWithDefault Set.empty key above
    order key rows
      | Set.member key (ancestors key) = conflict "cyclic parent relation"
      | otherwise = merge (map snd rows)
      where
        conflict reason = Left (reason ++ " at " ++ show (map fst rows))
        merge [] = Right []
        merge lists =
          let heads = [h | h:_ <- lists]
              blocked = Set.unions (Set.fromList (concatMap (drop 1) lists)
                                     : map ancestors (concat lists))
              remove h (x:xs) | h == x = xs
              remove _ xs = xs
          in case find (`Set.notMember` blocked) heads of
            Nothing -> conflict "contradictory parent order"
            Just h -> (h:) <$> merge (filter (not . null) (map (remove h) lists))
