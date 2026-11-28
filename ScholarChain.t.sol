// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/ScholarChain.sol";

/// Plays out the full ScholarChain story on a fake local blockchain.
/// Run with:  forge test -vv
contract ScholarChainTest is Test {
    ScholarChain sc;

    address ngo      = makeAddr("NGO");
    address giki     = makeAddr("GIKI");
    address donor    = makeAddr("Donor");
    address student  = makeAddr("Student");
    address stranger = makeAddr("Stranger");

    function setUp() public {
        vm.prank(ngo);
        sc = new ScholarChain();
        vm.deal(donor, 10 ether);
    }

    // ---------- The happy path: the demo story ----------
    function test_1_FullScholarshipStory() public {
        vm.prank(ngo);
        sc.addUniversity(giki, "GIKI");

        vm.prank(donor);
        sc.donate{value: 1 ether}();

        vm.prank(giki);
        uint256 id = sc.submitChallan("2025XXXX", student, 0.5 ether);

        uint256 before = giki.balance;
        vm.prank(ngo);
        sc.approveAndPay(id);
        assertEq(giki.balance - before, 0.5 ether);   // money went to the university
        assertEq(student.balance, 0);                  // the student never receives money

        vm.prank(student);
        sc.confirmFeeCredited(id);
        assertTrue(sc.getChallan(id).creditConfirmed);
        console.log("Scholarship paid to GIKI and confirmed by the student");
    }

    // ---------- Security checks: things that MUST fail ----------
    function test_2_StrangerCannotApprovePayments() public {
        _pendingChallan();
        vm.prank(stranger);
        vm.expectRevert("Only the NGO can do this");
        sc.approveAndPay(0);
    }

    function test_3_FakeUniversityCannotSubmitChallans() public {
        vm.prank(stranger);
        vm.expectRevert("Only a registered university can do this");
        sc.submitChallan("FAKE123", student, 1 ether);
    }

    function test_4_ChallanCannotBePaidTwice() public {
        _pendingChallan();
        vm.startPrank(ngo);
        sc.approveAndPay(0);
        vm.expectRevert("Challan already handled");
        sc.approveAndPay(0);
        vm.stopPrank();
    }

    function test_5_StudentCannotConfirmBeforePayment() public {
        _pendingChallan();
        vm.prank(student);
        vm.expectRevert("Challan has not been paid yet");
        sc.confirmFeeCredited(0);
    }

    function test_6_OnlyTheStudentCanFlag_AndFlagIsPublic() public {
        _pendingChallan();
        vm.prank(ngo);
        sc.approveAndPay(0);

        vm.prank(stranger);
        vm.expectRevert("Only this challan's student can flag it");
        sc.flagChallan(0, "fake");

        vm.prank(student);
        sc.flagChallan(0, "Fee not credited on portal");
        assertTrue(sc.getChallan(0).flagged);
        assertEq(sc.flagsAgainst(giki), 1);
    }

    function test_7_RemovedUniversityCannotBePaid() public {
        _pendingChallan();
        vm.startPrank(ngo);
        sc.removeUniversity(giki);
        vm.expectRevert("University is no longer a partner");
        sc.approveAndPay(0);
        vm.stopPrank();
    }

    function _pendingChallan() internal {
        vm.prank(ngo);
        sc.addUniversity(giki, "GIKI");
        vm.prank(donor);
        sc.donate{value: 5 ether}();
        vm.prank(giki);
        sc.submitChallan("2025XXXX", student, 1 ether);
    }
}
