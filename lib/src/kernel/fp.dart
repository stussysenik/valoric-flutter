// Functional primitives for Generative UI — the Category Theory substrate.
//
// Every Generative UI pipeline is a chain of transformations:
//   prompt → IR → runtime → widgets
//
// Each step can fail (malformed AI output, network errors, invalid state).
// These primitives make those failures explicit, composable, and total —
// no red screens, no silent drops, no runtime crashes from bad data.
//
// Mathematical mapping:
//   Result<T>     = Either monad (Left = failure, Right = success)
//   Morphism<A,B> = mapping from object A to object B
//   Functor<F>    = structure-preserving map (fmap)

/// Result<T> — the Either monad for Generative UI.
///
/// A Result is either a success ([Right]) containing a value of type [T],
/// or a failure ([Left]) containing an error. This is the monad that
/// prevents red screens: malformed AI output becomes a [Left] that renders
/// as a graceful fallback widget instead of crashing.
sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Right<T>;

  const factory Result.err(String error, {Object? cause}) = Left<T>;

  bool get isOk => this is Right<T>;
  bool get isErr => this is Left<T>;

  T? get valueOrNull => switch (this) {
        Right(value: final v) => v,
        Left() => null,
      };

  T getOrElse(T defaultValue) => switch (this) {
        Right(value: final v) => v,
        Left() => defaultValue,
      };

  /// FlatMap (bind) — the monadic chain. Apply [f] if [Right], propagate if [Left].
  Result<U> flatMap<U>(Result<U> Function(T) f) => switch (this) {
        Right(value: final v) => f(v),
        Left(error: final e, cause: final c) => Result.err(e, cause: c),
      };

  /// Map — transform the value if [Right], propagate if [Left].
  Result<U> map<U>(U Function(T) f) => switch (this) {
        Right(value: final v) => Result.ok(f(v)),
        Left(error: final e, cause: final c) => Result.err(e, cause: c),
      };

  /// Recover — transform a [Left] into a [Right] with a fallback.
  Result<T> recover(T Function(String error) f) => switch (this) {
        Right(value: final v) => Result.ok(v),
        Left(error: final e) => Result.ok(f(e)),
      };

  /// Tap — perform a side effect if [Right], return unchanged.
  Result<T> tap(void Function(T) f) {
    if (this is Right<T>) f((this as Right<T>).value);
    return this;
  }

  static Result<T> tryCatch<T>(T Function() compute) {
    try {
      return Result.ok(compute());
    } catch (e) {
      return Result.err(e.toString(), cause: e);
    }
  }
}

class Right<T> extends Result<T> {
  final T value;
  const Right(this.value);
}

class Left<T> extends Result<T> {
  final String error;
  final Object? cause;
  const Left(this.error, {this.cause});
}

/// Morphism<A, B> — a mapping from object A to object B in our category.
///
/// In Generative UI, morphisms are the transformations between data
/// representations: prompt → IR, IR → runtime, runtime → widgets.
/// Composing morphisms gives you the full pipeline.
class Morphism<A, B> {
  final B Function(A) _fn;
  const Morphism(this._fn);

  /// Apply the morphism to a value.
  B apply(A a) => _fn(a);

  /// Compose: this.then(other) = other ∘ this
  /// (apply this first, then other)
  Morphism<A, C> then<C>(Morphism<B, C> other) =>
      Morphism((a) => other.apply(_fn(a)));

  /// Compose with a function.
  Morphism<A, C> thenMap<C>(C Function(B) f) =>
      Morphism((a) => f(_fn(a)));

  /// Lift into Result — wrap the output in a Result.
  Morphism<A, Result<B>> lifted() =>
      Morphism((a) => Result.tryCatch(() => _fn(a)));

  /// Identity morphism.
  static Morphism<A, id<A>() => Morphism((a) => a);
}

/// Functor<F> — structure-preserving map.
///
/// A Functor lets you transform the inside of a container without changing
/// the structure. In UI, this means: transform your data, preserve your
/// widget hierarchy.
abstract class Functor<F> {
  /// fmap — apply a function to the contents of this functor.
  Functor<F> map<B>(B Function(dynamic) f);
}

/// List functor — fmap over a list preserves the list structure.
class ListFunctor<T> implements Functor<ListFunctor<T>> {
  final List<T> items;
  const ListFunctor(this.items);

  @override
  ListFunctor<U> map<U>(U Function(T) f) =>
      ListFunctor(items.map(f).toList());

  /// FlatMap — monadic bind for lists.
  ListFunctor<U> flatMap<U>(List<U> Function(T) f) =>
      ListFunctor(items.expand(f).toList());
}

/// A loading state monad — represents the three states of async data.
///
/// This is what Generative UI apps need: every piece of data can be
/// loading, loaded, or failed. The UI renders differently for each state.
sealed class Loadable<T> {
  const Loadable();

  const factory Loadable.loading() = Loading<T>;
  const factory Loadable.loaded(T value) = Loaded<T>;
  const factory Loadable.failed(String error) = Failed<T>;

  /// Map over the loaded value.
  Loadable<U> map<U>(U Function(T) f) => switch (this) {
        Loading() => const Loading(),
        Loaded(value: final v) => Loadable.loaded(f(v)),
        Failed(error: final e) => Loadable.failed(e),
      };

  /// FlatMap — chain loadable computations.
  Loadable<U> flatMap<U>(Loadable<U> Function(T) f) => switch (this) {
        Loading() => const Loading(),
        Loaded(value: final v) => f(v),
        Failed(error: final e) => Loadable.failed(e),
      };

  /// Get the value or null.
  T? get valueOrNull => switch (this) {
        Loaded(value: final v) => v,
        _ => null,
      };

  /// Get the value or a default.
  T getOrElse(T defaultValue) => valueOrNull ?? defaultValue;
}

class Loading<T> extends Loadable<T> {
  const Loading();
}

class Loaded<T> extends Loadable<T> {
  final T value;
  const Loaded(this.value);
}

class Failed<T> extends Loadable<T> {
  final String error;
  const Failed(this.error);
}
