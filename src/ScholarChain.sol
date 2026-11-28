// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ScholarChain - transparent NGO scholarships paid straight to university fee challans
/// @notice Donors fund a scholarship pool. The NGO can ONLY spend that pool by paying a
///         university-issued fee challan, and the money goes DIRECTLY to the university's wallet.
///         After payment, the STUDENT confirms from their own wallet that the fee was credited,
///         or publicly FLAGS it if it was not. The student never receives money - only confirms.
///         There is deliberately NO function that lets anyone withdraw funds to themselves.
contract ScholarChain {
    // =========================================================
    // ROLES
    // =========================================================

    // The wallet that deploys this contract becomes the NGO. "immutable" = can never change.
    address public immutable ngo;

    // Universities the NGO has approved as partners (only these can submit challans / receive money)
    mapping(address => bool) public isUniversity;
    mapping(address => string) public universityName;

    // Public reputation: how many paid challans students have flagged against each university
    mapping(address => uint256) public flagsAgainst;

    // =========================================================
    // CHALLANS (fee vouchers)
    // =========================================================

    enum Status { Pending, Paid, Rejected }

    struct Challan {
        uint256 id;
        address university;     // who issued the challan - and the ONLY address that can be paid for it
        address student;        // the student's own wallet - confirms the fee was credited (never receives money)
        string studentRef;      // student registration number (never put names/CNIC on a public chain)
        uint256 amount;         // fee amount in wei (1 AVAX = 10^18 wei)
        Status status;
        bool creditConfirmed;   // student confirmed "my fee was credited by the university"
        bool flagged;           // student reported "my fee was NOT credited"
        string flagReason;
        uint256 submittedAt;
        uint256 paidAt;
    }

    Challan[] private challans;

    // =========================================================
    // DONATION TRACKING (public, so anyone can audit)
    // =========================================================

    uint256 public totalDonated;
    uint256 public totalPaidOut;
    mapping(address => uint256) public donatedBy;

    // =========================================================
    // EVENTS - permanent public log of everything that happens
    // =========================================================

    event UniversityAdded(address indexed university, string name);
    event UniversityRemoved(address indexed university);
    event Donated(address indexed donor, uint256 amount);
    event ChallanSubmitted(uint256 indexed id, address indexed university, address indexed student, string studentRef, uint256 amount);
    event FeeCreditConfirmed(uint256 indexed id, address indexed student);
    event ScholarshipPaid(uint256 indexed id, address indexed university, string studentRef, uint256 amount);
    event ChallanRejected(uint256 indexed id, string reason);
    event ChallanFlagged(uint256 indexed id, address indexed university, string reason);

    // =========================================================
    // ACCESS CONTROL
    // =========================================================

    modifier onlyNGO() {
        require(msg.sender == ngo, "Only the NGO can do this");
        _;
    }

    modifier onlyUniversity() {
        require(isUniversity[msg.sender], "Only a registered university can do this");
        _;
    }

    modifier challanExists(uint256 id) {
        require(id < challans.length, "Challan does not exist");
        _;
    }

    constructor() {
        ngo = msg.sender;
    }

    // =========================================================
    // NGO: manage partner universities
    // =========================================================

    function addUniversity(address university, string calldata name) external onlyNGO {
        require(university != address(0), "Invalid address");
        isUniversity[university] = true;
        universityName[university] = name;
        emit UniversityAdded(university, name);
    }

    // Drop a university that cheats. It can no longer submit challans or be paid.
    function removeUniversity(address university) external onlyNGO {
        require(isUniversity[university], "Not a registered university");
        isUniversity[university] = false;
        emit UniversityRemoved(university);
    }

    // =========================================================
    // DONOR: anyone can donate to the pool
    // =========================================================

    function donate() public payable {
        require(msg.value > 0, "Donation must be more than 0");
        totalDonated += msg.value;
        donatedBy[msg.sender] += msg.value;
        emit Donated(msg.sender, msg.value);
    }

    // If someone sends AVAX straight to the contract address, count it as a donation too
    receive() external payable {
        donate();
    }

    // =========================================================
    // UNIVERSITY: submit a fee challan for a scholarship student
    // =========================================================

    function submitChallan(string calldata studentRef, address student, uint256 amount)
        external
        onlyUniversity
        returns (uint256 id)
    {
        require(bytes(studentRef).length > 0, "Student reference required");
        require(student != address(0), "Student wallet required");
        require(student != msg.sender, "Student wallet cannot be the university");
        require(amount > 0, "Amount must be more than 0");

        id = challans.length;
        challans.push(Challan({
            id: id,
            university: msg.sender,
            student: student,
            studentRef: studentRef,
            amount: amount,
            status: Status.Pending,
            creditConfirmed: false,
            flagged: false,
            flagReason: "",
            submittedAt: block.timestamp,
            paidAt: 0
        }));

        emit ChallanSubmitted(id, msg.sender, student, studentRef, amount);
    }

    // =========================================================
    // NGO: approve a challan -> money goes DIRECTLY to the university
    // The NGO decides WHO gets the scholarship, but can never redirect WHERE the money goes.
    // =========================================================

    function approveAndPay(uint256 id) external onlyNGO challanExists(id) {
        Challan storage c = challans[id];
        require(c.status == Status.Pending, "Challan already handled");
        require(isUniversity[c.university], "University is no longer a partner");
        require(address(this).balance >= c.amount, "Not enough funds in the pool");

        // Update records BEFORE sending money (standard protection against re-entrancy attacks)
        c.status = Status.Paid;
        c.paidAt = block.timestamp;
        totalPaidOut += c.amount;

        (bool ok, ) = payable(c.university).call{value: c.amount}("");
        require(ok, "Payment failed");

        emit ScholarshipPaid(id, c.university, c.studentRef, c.amount);
    }

    // NGO: reject a challan (e.g. student didn't qualify). Reason is stored publicly.
    function rejectChallan(uint256 id, string calldata reason) external onlyNGO challanExists(id) {
        Challan storage c = challans[id];
        require(c.status == Status.Pending, "Challan already handled");
        c.status = Status.Rejected;
        emit ChallanRejected(id, reason);
    }

    // =========================================================
    // STUDENT (after payment): confirm the university credited the fee...
    // =========================================================

    function confirmFeeCredited(uint256 id) external challanExists(id) {
        Challan storage c = challans[id];
        require(msg.sender == c.student, "Only this challan's student can confirm it");
        require(c.status == Status.Paid, "Challan has not been paid yet");
        require(!c.creditConfirmed && !c.flagged, "Student already responded");
        c.creditConfirmed = true;
        emit FeeCreditConfirmed(id, msg.sender);
    }

    // ...or publicly FLAG it if the fee was NOT credited.
    // Permanent, public evidence against the university - visible to every donor.
    function flagChallan(uint256 id, string calldata reason) external challanExists(id) {
        Challan storage c = challans[id];
        require(msg.sender == c.student, "Only this challan's student can flag it");
        require(c.status == Status.Paid, "Challan has not been paid yet");
        require(!c.creditConfirmed && !c.flagged, "Student already responded");
        c.flagged = true;
        c.flagReason = reason;
        flagsAgainst[c.university] += 1;
        emit ChallanFlagged(id, c.university, reason);
    }

    // =========================================================
    // READ-ONLY: anyone can check these for free (no gas)
    // =========================================================

    function poolBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function challanCount() external view returns (uint256) {
        return challans.length;
    }

    function getChallan(uint256 id) external view challanExists(id) returns (Challan memory) {
        return challans[id];
    }
}
