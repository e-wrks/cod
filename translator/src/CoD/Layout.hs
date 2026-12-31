-- Only inline storage depends on the target layout. Recursive links
-- cost one offset regardless of the size of the target.
module CoD.Layout (Layout(..), Field(..), Shape(..), layout, variants) where

import CoD.World
import CoD.Cpp (Measure(..), Cell(..))
import Data.ByteString (ByteString)
import qualified Data.Set as Set

data Field w = Field ByteString (SlotType (Head w)) (Shape w) Measure
data Shape w = Direct Cell | Embedded (Layout w)
data Layout w = Layout Measure Measure [Field w]

layout :: Scope w -> Head w -> Maybe (Layout w)
layout scope = record scope Set.empty

record :: Scope w -> Set.Set (Head w) -> Head w -> Maybe (Layout w)
record scope active key
  | Set.member key active = Nothing
  | otherwise = do
      RecordStorage members@(_:_) <- storageOf scope key
      place scope (Set.insert key active) 0 members

-- Tag at zero. Each arm starts after the same tag, with the ordinary
-- field alignment. Reserve enough room for the largest permitted arm,
-- including arms whose names are not selected by the reading scope.
variants :: Scope w -> Head w -> Maybe (Measure, Measure, [(ByteString,[Field w])])
variants scope key = do
  [tags@(_:_)] <- pure [xs | Choices xs <- contributions scope key]
  let supported (_, RefSlot _ _ _) = True
      supported (_, Inline (Builtin BooleanType)) = True
      supported (_, Inline h) = storageOf scope h == Just WordStorage
      supported _ = False
      combine (name, Layout size alignment fields) (end,required,arms) =
        (both max end size, both max required alignment, (name,fields):arms)
  if length tags > 256 || not (all (all supported . snd) tags) then Nothing else do
    layouts <- traverse (traverse (place scope Set.empty 1)) tags
    let (end,alignment,arms) = foldr combine (Measure 1 1, Measure 1 1, []) layouts
    pure (both align end alignment,alignment,arms)

align :: Integer -> Integer -> Integer
align n a = (n + a - 1) `div` a * a

both :: (Integer -> Integer -> Integer) -> Measure -> Measure -> Measure
both f (Measure a b) (Measure c d) = Measure (f a c) (f b d)

place :: Scope w -> Set.Set (Head w) -> Integer -> [(ByteString,SlotType (Head w))] -> Maybe (Layout w)
place scope active start = step (fixed start) (fixed 1) []
  where
    fixed n = Measure n n
    direct cell width = Just (Direct cell, width, width)
    storage _ (Inline (Builtin UInt64)) = direct WordCell (fixed 8)
    storage _ (Inline (Builtin BooleanType)) = direct Logical (fixed 1)
    storage _ (Inline (Builtin Int32Type)) = direct SignedCell (fixed 4)
    storage _ (Inline (Builtin UInt8)) = direct Octet (fixed 1)
    storage pending (Inline key) = case storageOf scope key of
      Just WordStorage -> direct WordCell (fixed 8)
      Just EnumStorage -> direct Octet (fixed 1)
      _ -> do
        child@(Layout size alignment _) <- record scope pending key
        pure (Embedded child, size, alignment)
    storage _ _ = direct Link (Measure 4 8)
    step end alignment fields [] =
      Just (Layout (both align end alignment) alignment (reverse fields))
    step end alignment fields ((name, slot):rest) = do
      (kind, size, required) <- storage active slot
      let pos = both align end required
      step (both (+) pos size) (both max alignment required)
        (Field name slot kind pos : fields) rest
