{-# LANGUAGE DeriveAnyClass #-}
-- Parameterize every connection in a method header. Publication replaces
-- local heads with declaration keys, receipt does the inverse.
module CoD.Contract where

import qualified CoD.Cpp as C
import Control.DeepSeq (NFData)
import Data.ByteString (ByteString)
import Data.List (elemIndex, nub)
import GHC.Generics (Generic)

data Access = ReadonlyTarget | WritableTarget deriving (Eq, Generic, NFData)
data Authority = BorrowOnly | CanAllocate deriving (Eq, Generic, NFData)
data ArrayType h = Bytes h h deriving (Eq, Functor, Generic, NFData)
data Kind h
  = Plain | NulFree | Writable h | Readonly h | EnumValue h
  | WordValue | Boolean | ByteValue | Region h | ProductLoan h Access Authority
  | ProductPointer h Access | HandleLoan h | HereBody | Pointer (ArrayType h)
  | ArrayTarget (ArrayType h) | ByteLoan (ArrayType h) | Fresh (ArrayType h)
  | IndexValue h deriving (Eq, Functor, Generic, NFData)

data Owner h = Acquired Int | Installation h | Launch | Image | Lexical
             | SelfOwner | Role ByteString deriving (Eq, Functor, Generic, NFData)
data Result h = Scalar C.Output | Copied (Kind h) | Owned h
              | Reference (ArrayType h) ByteString | Nullable (ArrayType h) ByteString
              | Existing h (Owner h) deriving (Eq, Functor, Generic, NFData)
data Formal h = Formal ByteString (Kind h) ByteString | ArraySelf (ArrayType h)
              | Supplier ByteString | ByValue ByteString (Kind h)
              deriving (Eq, Functor, Generic, NFData)
data Signature h = Signature [Formal h] (Maybe (Result h))
  deriving (Eq, Functor, Generic, NFData)

-- The first formal includes the receiver on a member. Distinguish shared
-- owner roles from independent ones without depending on binder spelling.
data Pattern h = LoanPattern (Kind h) Int | Receiver (ArrayType h)
               | HerePattern | ValuePattern (Kind h) deriving (Eq, Functor, Generic, NFData)

patterns :: Signature h -> [Pattern h]
patterns (Signature formals _) = map describe formals
  where
    roles = nub [r | Formal _ _ r <- formals]
    describe (Formal _ k r) | Just n <- elemIndex r roles = LoanPattern k n
    describe Formal{} = error "missing formal role"
    describe (ArraySelf a) = Receiver a
    describe (Supplier _) = HerePattern
    describe (ByValue _ k) = ValuePattern k
