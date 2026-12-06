# 🔺 ScholarChain

**Scholarships donors can verify, not just trust.**

ScholarChain is a smart contract on **Avalanche** that lets NGOs run scholarships transparently. Donations go into a pool that can **only** pay a university's fee challan, directly to the university's wallet. After payment, the **student confirms** their fee was credited, or **flags** it publicly. Nobody, not even the NGO, can withdraw the money for themselves.

Built solo for the **Team1 Pakistan Basecamp Hackathon** (GIKI, November 2026).

| | |
|---|---|
| 🎥 **Demo video** | [Watch on YouTube](https://youtu.be/Epbk3SBarPk) |
| 🌐 **Live app** | [mibrahimfarrukh.github.io/Scholarchain](https://mibrahimfarrukh.github.io/Scholarchain/) |
| 📜 **Contract (Avalanche Fuji testnet)** | [`0xCD89baE7dE4C91B9F5985802FB3C97ae161c1229`](https://testnet.snowtrace.io/address/0xCD89baE7dE4C91B9F5985802FB3C97ae161c1229) |
| ⛓️ **Network** | Avalanche C-Chain, Fuji testnet (chain ID 43113) |

---

## The problem

When someone donates to a scholarship fund, they give on **trust**:

- **Donors can't verify** where their money went once it reaches an NGO or a school.
- **Records can be changed.** Whoever controls the database can edit or delete payments, or invent "ghost" students.
- **Students have no voice.** They can't prove whether their fee was actually credited.

Lack of trust means fewer donations, and fewer students funded.

## The solution

| Feature | What it means |
|---|---|
| 🔒 **Locked pool** | Donations sit in a smart contract. The code has **no withdraw function**, so no person can take the money. |
| 🏫 **Paid directly** | The NGO decides *who* gets a scholarship, but the contract decides *where* the money goes: straight to the university's wallet, against a specific challan. |
| 🎓 **Student confirms** | After payment, the student confirms "my fee was credited" from their own wallet, or **flags** it publicly. Flags count against the university forever. |
| 📖 **Public ledger** | Every donation, challan, payment and confirmation is a permanent, public transaction anyone can check on Snowtrace. |

## How it works

```
 Donor ──donates──▶  ScholarChain contract (pool)
                              │
 University ──submits challan (student reg no. + student wallet + fee)
                              │
 NGO ──approves──▶  contract pays the fee ──▶ University wallet
                              │
 Student ──confirms ✅ "fee credited"   or   flags 🚩 "not credited"
                              │
 Anyone ──checks the public ledger / Snowtrace
```

### Roles

| Role | Can do | Cannot do |
|---|---|---|
| **NGO** (deployer) | Register / remove partner universities, approve or reject challans | Withdraw donations, or send money anywhere except the university on the challan |
| **University** | Submit fee challans for scholarship students | Submit challans unless registered; use its own wallet as the "student" |
| **Donor** | Donate any amount, see exactly where it went | – |
| **Student** | Confirm or flag their own paid challan | Receive money (they only confirm) |

## Why blockchain (and not just a database)?

| | Normal database | ScholarChain |
|---|---|---|
| Who controls the records? | The NGO or university | No single party |
| Can a payment be edited or deleted? | Yes, quietly | No, every record is permanent |
| Who can check where money went? | Only insiders | Anyone |
| Can the NGO withdraw donations? | Yes | No, there is no such function |

## Security rules (enforced by the contract and tested)

- ✅ Only the NGO can approve payments: *"Only the NGO can do this"*
- ✅ Only registered universities can submit challans
- ✅ A challan can't be paid twice
- ✅ The pool can't pay more than it holds
- ✅ Only the challan's own student can confirm or flag it, and only after it's paid
- ✅ A removed university can't be paid
- ✅ Records are updated **before** money is sent (re-entrancy protection)

## Honest limits

Blockchain doesn't make fraud *impossible*. It makes it **visible, permanent and traceable**. The contract only knows what people tell it (the "oracle problem"): a dishonest university could still submit a fake challan. ScholarChain's answer is that every action is signed and public, students can flag unpaid fees, and the NGO can remove universities that cheat. In a production version, the **bank would sign the payment confirmation**, so the university can't fake it.

## Tech stack

- **Smart contract:** Solidity 0.8.24 (`src/ScholarChain.sol`)
- **Tests:** Foundry (`test/ScholarChain.t.sol`)
- **Frontend:** a single `index.html` using ethers.js v6, no backend
- **Wallet:** Core (Avalanche's wallet)
- **Network:** Avalanche Fuji C-Chain testnet

## Run it yourself

### The app
1. Install the **Core** wallet extension in Chrome, turn on **Testnet mode**, and get test AVAX from the [Builder Hub faucet](https://build.avax.network/console/primary-network/faucet).
2. Open the live app link above (or serve this folder locally: `python3 -m http.server 8000`, then open `http://localhost:8000`).
3. Connect Core. The app detects your role (NGO / University / Donor / Student) automatically.
4. To deploy your own copy, click **change contract → Deploy ScholarChain**. The wallet that deploys becomes the NGO.

> Wallet extensions don't work on a file opened by double-click; use the live link or a local server.

### The tests
```bash
# install Foundry: https://book.getfoundry.sh
forge install foundry-rs/forge-std --no-git
forge test -vv
```

## Roadmap

- 💱 Pay in a PKR stablecoin or through bank rails instead of AVAX
- 🏦 Bank-signed payment confirmations (solves the oracle problem)
- ⛽ NGO-sponsored gas, so students confirm for free
- 🤖 AI that reads bank receipts and matches them to challans
- 🚀 Pilot with one NGO and one university, then Avalanche mainnet

## Built by

**M. Ibrahim Farrukh**, Data Science student at GIKI.

*Test AVAX on Fuji has no real value. Rupee amounts in the app use a fixed demo rate.*
