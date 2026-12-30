-- Private, relocatable layouts. A recursive link costs one offset
-- regardless of whether its target's fields have been collected.
module CoD.Layout (Layout(..), Field(..), layout) where

import CoD.World
import CoD.Cpp (Measure(..), Cell(..))
import Data.ByteString (ByteString)

data Field w = Field ByteString (SlotType (Head w)) Cell Measure
data Layout w = Layout Measure Measure [Field w]

layout :: Scope w -> Head w -> Maybe (Layout w)
layout scope headType = do
  RecordStorage members@(_:_) <- storageOf scope headType
  place (Measure 0 0) (fixed 1) [] members
  where
    fixed n = Measure n n
    both f (Measure a b) (Measure c d) = Measure (f a c) (f b d)
    align n a = (n + a - 1) `div` a * a
    storage (Inline (Builtin UInt64)) = Just (WordCell, fixed 8)
    storage (Inline key) = case storageOf scope key of
      Just WordStorage -> Just (WordCell, fixed 8)
      Just EnumStorage -> Just (Octet, fixed 1)
      _ -> Nothing
    storage _ = Just (Link, Measure 4 8)
    place end alignment fields [] =
      Just (Layout (both align end alignment) alignment (reverse fields))
    place end alignment fields ((name, slot):rest) = do
      (cell, width) <- storage slot
      let start = both align end width
      place (both (+) start width) (both max alignment width)
        (Field name slot cell start : fields) rest
