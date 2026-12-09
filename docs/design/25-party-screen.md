# The party screen: what is left

The rest is built and stated in [the spec](../spec/party-screens.md); the original design is [archived](archive/25-party-screen.md).

## Studio's other party screen modes

Studio's `call_party_menu(var, party, mode, extend_data)` handles `:map`,
`:select` and `:menu`. Its modes `:item`, `:hold`, `:battle`, `:absofusion`
and `:separate` are not handled yet: logged once, variable `var` set to -1.
The engine's screen has the `use`, `give` and `battle` modes they would
open; fusions (`:absofusion`, `:separate`) wait for a fusion feature.
