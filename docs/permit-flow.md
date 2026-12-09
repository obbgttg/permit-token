# Permit flow

## Inputs

- owner
- spender
- value
- deadline
- v, r, s

## Digest

The contract hashes the EIP-712 domain and this struct:

Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)

The nonce comes from the owner account and must match the current value.

## Checks

1. Deadline must not be in the past.
2. v must be 27 or 28.
3. s must be in the lower half of the curve order.
4. ecrecover must return the owner.
5. The owner and spender must be non-zero.

## Effects

The nonce increments, then the allowance is written and an Approval event fires.
A relayer cannot reuse the same signature because the nonce changes.

## Relayer notes

Submit the transaction before the deadline. If the owner sends another permit first,
the nonce moves and the older signature becomes invalid.
