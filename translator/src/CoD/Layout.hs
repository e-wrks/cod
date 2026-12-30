-- Private, relocatable layouts. A recursive link costs one offset
-- regardless of whether its target's fields have been collected.
module CoD.Layout (Layout(..), Field(..), layout) where

import CoD.World
import CoD.Cpp (Measure(..), Cell(..))
import Data.ByteString (ByteString)
import qualified Data.Set as Set

data Field = Field ByteString SlotType Cell Measure
data Layout = Layout Measure Measure [Field]

layout :: Scope -> Head -> Maybe Layout
layout scope headType = do
  [members] <- pure [fs | ProductFields fs <- facts headType]
  place (Measure 0 0) (fixed 1) [] members
  where
    facts = Set.toList . contributions scope
    fixed n = Measure n n
    both f (Measure a b) (Measure c d) = Measure (f a c) (f b d)
    align n a = (n + a - 1) `div` a * a
    storage (Inline key)
      | WordBrand `elem` facts key = Just (WordCell, fixed 8)
      | any isEnum (facts key) = Just (Octet, fixed 1)
      | otherwise = Nothing
    storage _ = Just (Link, Measure 4 8)
    isEnum ByteEnum{} = True
    isEnum _ = False
    place end alignment fields [] =
      Just (Layout (both align end alignment) alignment (reverse fields))
    place end alignment fields ((name, slot):rest) = do
      (cell, width) <- storage slot
      let start = both align end width
      place (both (+) start width) (both max alignment width)
        (Field name slot cell start : fields) rest
