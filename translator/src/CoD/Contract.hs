{-# LANGUAGE DeriveAnyClass #-}
-- Parameterize every connection in a method header. Publication replaces
-- local heads with declaration keys, receipt does the inverse.
module CoD.Contract where

import qualified CoD.Cpp as C
import Control.DeepSeq (NFData)
import Data.ByteString (ByteString)
import qualified Data.Map.Strict as Map
import Data.List (mapAccumL)
import GHC.Generics (Generic)

data HereResult h = ReturnsVoid | ReturnsBool | ReturnsLoan h deriving (Eq, Ord, Functor, Generic, NFData)
data Access = ReadonlyTarget | WritableTarget deriving (Eq, Ord, Generic, NFData)
data Authority = BorrowOnly | CanAllocate deriving (Eq, Ord, Generic, NFData)
-- The declared array, its index domain and its elements play separate
-- roles. Equal storage widths do not imply interchangeable brands.
data Elements h = Octets | Codes h | BrandedWords h | Records h deriving (Eq, Ord, Functor, Generic, NFData)
data ArrayType h = ArrayType h h (Elements h) deriving (Eq, Ord, Functor, Generic, NFData)
data Kind h
  = ResultBacking | Plain | NulFree | Writable h | Readonly h | EnumValue h | EnumRef h
  | RunePredicate | RuneValue | WordValue | IndexRef h | WordRef | SignedValue | Int32Value | Boolean | BooleanRef | ByteValue | Region h | ProductLoan h Access Authority
  | ProductPointer h Access Authority | HandleLoan h | HereBody (HereResult h) | HereInputs (HereResult h) [Formal h] | HereReader Access | AbstractLoan | AbstractPointer ByteString | Pointer (ArrayType h)
  | ArrayLoan (ArrayType h) Access Authority | Fresh (ArrayType h)
  | ChoiceValue h [(ByteString, [(ByteString, h)])]
  | WordProduct h [(ByteString,h)]
  -- Path access limits derived loans. Only the listed owners allow placement.
  | LexicalView Access (View h) [Owner h] | IndexValue h deriving (Eq, Ord, Functor, Generic, NFData)

data Owner h = Constructing | Acquired Int | Installation h | SymbolRole h ByteString | Launch | Image | Lexical | Enclosing Int
             | SelfOwner | Role ByteString deriving (Eq, Ord, Functor, Generic, NFData)
-- Fixed slots in declaration order. The slot and its target can have
-- different access. Owner correspondence is independent of both.
data Component h = Component ByteString Access h (Owner h)
  deriving (Eq, Ord, Functor, Generic, NFData)
data View h = View h [Component h] deriving (Eq, Ord, Functor, Generic, NFData)
data Result h = NamedWords [ByteString] | Delivered (View h) | Initialized h | Scalar C.Output | Copied (Kind h) | Owned h
              | BorrowedArray (ArrayType h) (Owner h)
              | Reference (ArrayType h) ByteString | Nullable (ArrayType h) ByteString
              | Existing h Access (Owner h) | ReadView h (Owner h)
              | WritableView h (Owner h)
              | PlacedRecord h Access ByteString | PlacedPointer h Access ByteString
              | AbstractResult ByteString ByteString Access | AbstractNullable ByteString ByteString Access deriving (Eq, Functor, Generic, NFData)
data Formal h = Formal ByteString (Kind h) ByteString | ImplicitSelf (Kind h)
              | ViewInput ByteString Access (View h) [(ByteString,Authority)]
              | Supplier ByteString (HereResult h) | ByValue ByteString (Kind h)
              deriving (Eq, Ord, Functor, Generic, NFData)
-- Binder order belongs to the original declaration, independently of
-- which roles occur in its inputs or can be inferred at a call.
data Binder = TypeSlot ByteString | OwnerSlot ByteString deriving (Eq, Generic, NFData)
data Signature h = Signature [Binder] [Formal h] (Maybe (Result h))
  deriving (Eq, Functor, Generic, NFData)

-- The first formal includes the receiver on a member. Distinguish shared
-- owner roles from independent ones without depending on binder spelling.
data Pattern h = LoanPattern (Kind h) Int | Receiver (Kind h)
               | ViewPattern Access h [(Int, Authority)]
               | GroupPattern (HereResult h) [Pattern h] | HerePattern (HereResult h) | ValuePattern (Kind h) deriving (Eq, Ord, Functor, Generic, NFData)

patterns :: Signature h -> [Pattern h]
patterns (Signature _ formals _) = snd (mapAccumL describe Map.empty formals)
  where
    number roles r =
      let n = Map.findWithDefault (Map.size roles) r roles
      in (Map.insert r n roles, n)
    describe roles (Formal _ k r) = LoanPattern k <$> number roles r
    describe roles (ViewInput _ access (View h _) args) =
      let role seen (r,grant) = (,grant) <$> number seen r
      in ViewPattern access h <$> mapAccumL role roles args
    describe roles (ImplicitSelf k) = (roles, Receiver k)
    describe roles (Supplier _ result) = (roles, HerePattern result)
    describe roles (ByValue _ (HereInputs result args)) = GroupPattern result <$> mapAccumL describe roles args
    describe roles (ByValue _ k) = (roles, ValuePattern k)
