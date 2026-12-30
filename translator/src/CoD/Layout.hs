-- Only inline storage depends on the target layout. Recursive links
-- cost one offset regardless of the size of the target.
module CoD.Layout (Layout(..), Field(..), Shape(..), layout) where

import CoD.World
import CoD.Cpp (Measure(..), Cell(..))
import Data.ByteString (ByteString)
import qualified Data.Set as Set

data Field w = Field ByteString (SlotType (Head w)) (Shape w) Measure
data Shape w = Direct Cell | Embedded (Layout w)
data Layout w = Layout Measure Measure [Field w]

layout :: Scope w -> Head w -> Maybe (Layout w)
layout scope = build Set.empty
  where
    fixed n = Measure n n
    both f (Measure a b) (Measure c d) = Measure (f a c) (f b d)
    align n a = (n + a - 1) `div` a * a
    direct cell width = Just (Direct cell, width, width)
    storage _ (Inline (Builtin UInt64)) = direct WordCell (fixed 8)
    storage _ (Inline (Builtin BooleanType)) = direct Logical (fixed 1)
    storage _ (Inline (Builtin UInt8)) = direct Octet (fixed 1)
    storage pending (Inline key) = case storageOf scope key of
      Just WordStorage -> direct WordCell (fixed 8)
      Just EnumStorage -> direct Octet (fixed 1)
      _ -> do
        child@(Layout size alignment _) <- build pending key
        pure (Embedded child, size, alignment)
    storage _ _ = direct Link (Measure 4 8)
    build active key
      | Set.member key active = Nothing
      | otherwise = do
          RecordStorage members@(_:_) <- storageOf scope key
          place (Measure 0 0) (fixed 1) [] members
      where
        place end alignment fields [] =
          Just (Layout (both align end alignment) alignment (reverse fields))
        place end alignment fields ((name, slot):rest) = do
          (kind, size, required) <- storage (Set.insert key active) slot
          let start = both align end required
          place (both (+) start size) (both max alignment required)
            (Field name slot kind start : fields) rest
