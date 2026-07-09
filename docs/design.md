# Design notes

## Goal

Allow token holders to approve a spender with a signature instead of a transaction.
The relayer pays gas, while the owner authorizes the exact allowance and deadline.

## Domain

The domain separator binds the token to:

- `name`
- version string `1`
- `block.chainid`
- token address

This prevents signatures from being replayed on another chain or contract.

## Permit digest

The signed struct is:

```text
Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)
```

The digest is the EIP-712 hash of the domain separator and struct hash. The contract
recovers the signer with `ecrecover` and checks it against the supplied owner.

## Nonces

Each owner has one nonce. A successful permit increments the nonce before writing the
allowance, so the same signature cannot be used twice.

## Failure modes

- Expired deadline: revert before signature recovery.
- Invalid signature: recovered address is zero or not the owner.
- Zero owner or spender: rejected by the internal approval helper.
- Insufficient balance or allowance: rejected by transfer paths.

## Scope

No hooks, no permit batching, and no upgradeability. The bytecode is intended to stay
small enough for straightforward review and deployment.
