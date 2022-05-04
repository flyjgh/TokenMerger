# Token Merger

## overview

this contract allows a user to create a merged token 𝑇ₘ from multiple tokens Λᵢ.

after creation, users can interact with this contract to mint the merged token 𝑇ₘ, or get back the deposited tokens Λᵢ.

Flashmint functionality can be enabled at contract creation.  
Flashmint doesn't incur any fee for the user.

___once created, this contract is immutable, and does not belong to anyone___

## utilisation

Bob wants to merge three tokens Λ₁, Λ₂ and Λ₃ into a new token 𝑇ₘ with ratio 50%|25%|25%.  
he initializes a contract, then deposits 100 Λ₁, 50 Λ₂ and 50 Λ₃ and get back 200 𝑇ₘ.

Siloë wants to mint some 𝑇ₘ.  
She has to respect the token ratio defined by Bob.  
She chooses to mint 500 𝑇ₘ, so she approves 250 Λ₁, 125 Λ₂ and 125 Λ₃, then call the mint() function.

Hugo wants to flashmint some 𝑇ₘ.  
He doesn't need to deposit any tokens, nor pay any fee for doing so.  
The only constraint to be respected is that he gives back at least the same amount of 𝑇ₘ as he minted.

Later on, Siloë wants to redeem some of the tokens 𝑇ₘ.  
She give back 80 𝑇ₘ by calling the burn fn, and gets back 40 Λ₁, 20 Λ₂ and 20 Λ₃.

## example

A lending protocol wishes to implement loans backed by two tokens:

* ETH and DAI with initial  ___price ratio___ of 40% | 60%.  

Let's assume the price of ETH is 3000 USD, and 1 DAI == 1.01 USD.

The initial ratio will then be:

* $r = 1 | (\frac{60×\frac{3000}{1.01}}{40})$

* $multiplier = 100 / (1 + (\frac{60×\frac{3000}{1.01}}{40}))$

* $r = 1×multiplier×10¹⁸ | (\frac{60×\frac{3000}{1.01}}{40})×multiplier×10¹⁸$

To achieve this, they create a merged token 𝐸𝑇𝐻/𝐷𝐴𝐼 with 10 ETH and 44554 DAI, and accept it as collateral, allowing users to borrow against a ratio of ETH and DAI.

## use-cases

A protocol issues a governance token 𝑋 to participate in governance decisions.  
It wants to implement voting-escrow logic to further incentivize AMM pools but don't want to let users be exposed to 100% of the volatility of the token.  
Instead of making users lock 𝑋, it will create 𝑋/𝐷𝐴𝐼₅₀₋₅₀ token for people to lock.

An immutable DEX wants to allow exchanges with multiple tokens Λᵢ.  
they create a merged token 𝑇ₘ by merging Λᵢ.  
They create a token/𝑇ₘ pool.

A lending plateform wants to implement under-collateralized loans.  
They want to use collateral 𝑇, and a social token 𝑆𝑇.  
They create a merged token 𝑇/𝑆𝑇₈₀₋₂₀ and allows to borrow against it.

A protocol wants to generate more revenue by increasing arbitrage on their plateform.  
They issue merged tokens and create swap pools for users to arbitrage the price of the merged tokens.  
They also enable the flashmint functionality to facilitate arbitrage and generate more revenue.
