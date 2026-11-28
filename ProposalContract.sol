
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract ProposalContract {

    // ****************** Data **********************

    address public owner;

    uint256 private counter;

    struct Proposal {
        string title;
        string description;
        uint256 approve;
        uint256 reject;
        uint256 pass;
        uint256 total_vote_to_end;
        bool current_state;
        bool is_active;
    }

    mapping(uint256 => Proposal) private proposal_history;

    mapping(uint256 => mapping(address => bool)) private voted_addresses;

    // ****************** Events **********************

    event ProposalCreated(
        uint256 indexed proposalId,
        string title,
        uint256 voteLimit
    );

    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        uint8 choice
    );

    event ProposalEnded(
        uint256 indexed proposalId,
        bool accepted
    );

    event OwnerChanged(
        address indexed previousOwner,
        address indexed newOwner
    );

    // ****************** Constructor **********************

    constructor() {
        owner = msg.sender;
    }

    // ****************** Modifiers **********************

    modifier onlyOwner() {
        require(
            msg.sender == owner,
            "Only the owner can call this function"
        );
        _;
    }

    modifier active() {
        require(
            proposal_history[counter].is_active,
            "The proposal is not active"
        );
        _;
    }

    modifier newVoter(address _address) {
        require(
            _address != owner,
            "The owner cannot vote"
        );

        require(
            !isVoted(_address),
            "Address has already voted"
        );
        _;
    }

    // ****************** Execute Functions **********************

    function setOwner(address new_owner) external onlyOwner {
        require(
            new_owner != address(0),
            "Invalid owner address"
        );

        require(
            !proposal_history[counter].is_active,
            "Cannot change owner during an active proposal"
        );

        emit OwnerChanged(owner, new_owner);

        owner = new_owner;
    }

    function create(
        string calldata _title,
        string calldata _description,
        uint256 _total_vote_to_end
    ) external onlyOwner {

        require(
            !proposal_history[counter].is_active,
            "A proposal is already active"
        );

        require(
            bytes(_title).length > 0,
            "Title cannot be empty"
        );

        require(
            bytes(_description).length > 0,
            "Description cannot be empty"
        );

        require(
            _total_vote_to_end > 0,
            "Vote limit must be greater than zero"
        );

        counter += 1;

        proposal_history[counter] = Proposal(
            _title,
            _description,
            0,
            0,
            0,
            _total_vote_to_end,
            false,
            true
        );

        emit ProposalCreated(
            counter,
            _title,
            _total_vote_to_end
        );
    }

    function vote(uint8 choice)
        external
        active
        newVoter(msg.sender)
    {
        require(
            choice <= 2,
            "Invalid voting choice"
        );

        Proposal storage proposal = proposal_history[counter];

        voted_addresses[counter][msg.sender] = true;

        if (choice == 1) {
            proposal.approve += 1;
        } else if (choice == 2) {
            proposal.reject += 1;
        } else {
            proposal.pass += 1;
        }

        proposal.current_state = calculateCurrentState();

        uint256 total_votes =
            proposal.approve +
            proposal.reject +
            proposal.pass;

        emit VoteCast(counter, msg.sender, choice);

        if (total_votes >= proposal.total_vote_to_end) {
            endProposal();
        }
    }

    function terminateProposal() external onlyOwner active {
        endProposal();
    }

    // ****************** Helper Functions **********************

    function endProposal() private {
        Proposal storage proposal = proposal_history[counter];

        proposal.is_active = false;

        emit ProposalEnded(
            counter,
            proposal.current_state
        );
    }

    // Challenge 3: Require at least 60% approval.
    function calculateCurrentState()
        private
        view
        returns (bool)
    {
        Proposal storage proposal = proposal_history[counter];

        uint256 total_votes =
            proposal.approve +
            proposal.reject +
            proposal.pass;

        if (total_votes == 0) {
            return false;
        }

        // Calculate ceil(total_votes * 3 / 5)
        // without risking multiplication overflow.
        uint256 required_approvals =
            (total_votes / 5) * 3 +
            ((total_votes % 5) * 3 + 4) / 5;

        return proposal.approve >= required_approvals;
    }

    // ****************** Query Functions **********************

    function isVoted(address _address)
        public
        view
        returns (bool)
    {
        return voted_addresses[counter][_address];
    }

    function getCurrentProposal()
        external
        view
        returns (Proposal memory)
    {
        require(counter > 0, "No proposal exists");

        return proposal_history[counter];
    }

    function getProposal(uint256 number)
        external
        view
        returns (Proposal memory)
    {
        require(
            number > 0 && number <= counter,
            "Proposal does not exist"
        );

        return proposal_history[number];
    }

    function getProposalCount()
        external
        view
        returns (uint256)
    {
        return counter;
    }

    function hasVoted(
        uint256 proposalId,
        address voter
    ) external view returns (bool) {
        require(
            proposalId > 0 && proposalId <= counter,
            "Proposal does not exist"
        );

        return voted_addresses[proposalId][voter];
    }
}
