# Riverpod asynchronous state and actions

Read this reference when an implementation uses asynchronous provider state, manual async actions, cancellation or concurrency, retry/refetch behavior, provider errors, or a provider's `.future`.

## Prefer provider-owned computation

Use `ref.watch` in `build` for dependencies whose changes should recompute the provider. Use `ref.read` for event-time access. Reading a command dependency does not subscribe to changes. Also watch it in `build` if a change must invalidate in-flight work. A stored object reference does not guarantee freshness or a particular lifetime.

Riverpod owns an asynchronous provider's build result and discards obsolete build completions. Keep writes and other non-idempotent actions out of `build`, which can rerun or retry. For a simple reload, prefer `ref.invalidateSelf()` or invalidate the provider from the UI. Invalidation schedules recomputation. It does not cancel the underlying Future. If the UI must await a reload, consume the refreshed provider's `.future` and handle failure at that boundary.

Generated providers auto-dispose by default. Keep that default for parameterized page state. Use `@Riverpod(keepAlive: true)` only when the dependency's intended lifetime requires it, such as an app-wide cache. Dispose owned clients and subscriptions with `ref.onDispose`. Retaining a field does not make a dependency app-wide.

## Manual async action lifetime and supersession

When an action assigns state after an `await`, capture the current `ref` as `capturedRef` and required dependencies before the asynchronous gap. Check `capturedRef.mounted` before subsequent ref or state access. The Notifier's current `ref` may belong to a newer build.

In Riverpod 3.5.0, invalidation invokes `onDispose` before the scheduled rebuild, but the captured ref may still be mounted during that gap. If supersession must take effect immediately, register a synchronous local obsolete guard with `capturedRef.onDispose` before the first `await`. In the callback, mark the action obsolete before requesting optional transport cancellation. Cancellation alone cannot suppress a success already queued for delivery. After awaiting, check both the obsolete guard and captured ref's `mounted` before writing state.

Unregister per-action disposal callbacks in `finally` when the action finishes. Do not write provider state from disposal callbacks. Choose an explicit overlap policy such as rejecting duplicates, serializing, or discarding superseded results. A mounted check alone does not order concurrent responses. Keep command progress and errors separate from loaded page data when replacing the whole page would lose useful state.

For a tested manual-action implementation, see the `GuardedAction` class in the [profile example synthetic tests](profile-example.md#synthetic-tests).

## Refresh rendering and retry

Choose refresh rendering deliberately. In Riverpod 3.5.0, `AsyncValue.when` defaults to `skipLoadingOnRefresh: true` and `skipLoadingOnReload: false` ([API reference](https://pub.dev/documentation/riverpod/latest/riverpod/AsyncValueExtensions/when.html)). A refresh may therefore retain prior data while a dependency reload shows loading. Set the relevant argument explicitly when the interface needs different behavior. Dart pattern matching over `AsyncValue` is also valid.

Riverpod 3 retries failed provider computations by default. Configure retry for fallible asynchronous providers so only known transient failures are retried, with a bound. Riverpod's default retry policy skips `ProviderException`, avoiding retries when a dependent provider is not the source of the problem. A custom retry policy should also skip wrapped or upstream provider errors. Do not automatically retry business rejection, invalid input, invalid payloads, or programming errors. `AsyncValue.guard` in an action does not invoke provider-build retry. In Riverpod 3.5.0, `ref.invalidateSelf(asReload: true)` can request a hard reload with a fresh retry budget.

## Failures, reads, and `.future`

When awaiting one field from an asynchronous provider, `selectAsync` can expose that field while preserving the provider's async dependency; use an immutable selected value. See Riverpod's [select guide](https://riverpod.dev/docs/how_to/select).

Unwrap expected domain failures at the presentation boundary. Throw the original `Failure` when it implements `Exception`, or use a typed wrapper that preserves it. Preserve machine-readable codes and map them to localized UI messages. Do not render raw exceptions or SDK messages.

`AsyncValue.error` exposes the error it received, which may already be wrapped by an upstream provider. A synchronous failed-provider read can throw `ProviderException`, exported by `package:flutter_riverpod/misc.dart`. See the [API reference](https://pub.dev/documentation/flutter_riverpod/latest/misc/ProviderException-class.html). A provider's `.future` can propagate the original failure or a wrapper, including an upstream `ProviderException`. Handle the boundary actually used.

Disposal does not necessarily stop a pending Future. If a backing Future already exists, it may still complete for its current listener. If the provider is disposed while loading and no asynchronous result remains, `ProviderDisposedException` (also exported by `package:flutter_riverpod/misc.dart`) may be raised when awaiting `.future`. A pending `.future` without a backing result is distinct from an already-started computation that can still complete. Dispose owned work when cancellation is supported and protect any manual post-await state writes as described above.

## Versioned details

The invalidation-gap behavior, hard-reload retry behavior, wrapped provider errors, and disposal cases above are verified against Riverpod 3.5.0 in the [runnable profile example](profile-example.md). Check the installed Riverpod version before relying on version-specific lifecycle details.

See the official guides for [automatic disposal](https://riverpod.dev/docs/concepts2/auto_dispose), [automatic retry](https://riverpod.dev/docs/concepts2/retry), and the [Riverpod 3.5.0 lifecycle source](https://github.com/rrousselGit/riverpod/blob/riverpod-v3.5.0/packages/riverpod/lib/src/core/element.dart) and [Ref source](https://github.com/rrousselGit/riverpod/blob/riverpod-v3.5.0/packages/riverpod/lib/src/core/ref.dart).
