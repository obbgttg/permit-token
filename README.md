# permit-token

A small ERC-20 style token with EIP-2612 permit approvals. Holders can sign an approval
off-chain, and any relayer can submit it without the holder paying gas first.

## Motivation

Approvals normally require an on-chain transaction from the token owner. A signed permit
moves that approval to a message, which is useful for meta-transactions, relayers, and
airdrop claim flows.

## Behavior

- Implements `permit(owner, spender, value, deadline, v, r, s)`.
- Builds an EIP-712 domain separator from the token name, version `1`, chain id, and address.
- Stores one nonce per owner and increments it after a valid signature.
- Reverts on expired deadlines, zero addresses, and invalid `v`, `r`, or `s` values.
- Keeps the constructor supply fixed; the owner can mint additional supply.
- Burns from the caller's balance with `burn(value)`.
- Exposes `batchAllowance`, `batchBalanceOf`, and `permitNonce` for read-only checks.

## Usage

Compile the standalone contract with solc 0.8.20 or newer:

```sh
solc --bin --abi PermitToken.sol
```

Deploy with a name, symbol, and initial supply:

```solidity
PermitToken token = new PermitToken("Permit Token", "PRM", 1_000_000e18);
```

Sign the EIP-712 digest off-chain, then submit the permit:

```solidity
token.permit(owner, spender, amount, deadline, v, r, s);
```

## Edge cases

- A permit cannot be replayed because the owner nonce advances on success.
- `deadline` is inclusive; `block.timestamp > deadline` reverts.
- `type(uint256).max` allowance is not reduced by `transferFrom`.
- The domain separator is immutable for the deployed chain and contract address.
- Signatures require the standard 27/28 `v` values.

## Caveats

- No transfer hooks, permit batching, or permit2-style unordered nonces.
- The compile helper expects `solc` on `PATH`; it does not install the compiler.
- This is unaudited sample code; review storage and signature rules before production use.

## Tests

```sh
python3 script/compile.py
```
