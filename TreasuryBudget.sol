// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title TreasuryBudget
/// @notice Tracks monthly category budgets for a treasury and logs every spend.
/// @dev Periods are fixed 30-day windows derived from block.timestamp.
contract TreasuryBudget {
    /// @notice Stored budget state for one category.
    struct Budget {
        uint256 amount;
        uint256 spent;
        uint64 period;
        bool exists;
    }

    /// @notice Current administrator allowed to set budgets and spend.
    address public admin;

    /// @notice Number of categories that have been created.
    uint256 public categoryCount;

    mapping(bytes32 => Budget) private _budgets;
    bytes32[] private _categories;

    /// @notice Emitted when the admin address changes.
    event AdminChanged(address indexed previousAdmin, address indexed nextAdmin);
    /// @notice Emitted when a category is created.
    event CategoryCreated(bytes32 indexed category);
    /// @notice Emitted when a budget amount is set for a period.
    event BudgetSet(bytes32 indexed category, uint256 amount, uint64 period);
    /// @notice Emitted for every successful spend.
    event Spent(bytes32 indexed category, address indexed spender, uint256 amount, uint256 remaining, uint64 period);
    /// @notice Emitted when a lazy reset rolls a category into a new period.
    event BudgetReset(bytes32 indexed category, uint64 previousPeriod, uint64 nextPeriod, uint256 previousSpent);

    error NotAdmin(address caller);
    error ZeroAddress();
    error ZeroAmount();
    error UnknownCategory(bytes32 category);
    error BudgetExceeded(bytes32 category, uint256 requested, uint256 remaining);
    error LengthMismatch(uint256 categoriesLength, uint256 amountsLength);

    modifier onlyAdmin() {
        if (msg.sender != admin) revert NotAdmin(msg.sender);
        _;
    }

    constructor() {
        admin = msg.sender;
        emit AdminChanged(address(0), msg.sender);
    }

    /// @notice Replaces the current administrator.
    function setAdmin(address nextAdmin) external onlyAdmin {
        if (nextAdmin == address(0)) revert ZeroAddress();
        emit AdminChanged(admin, nextAdmin);
        admin = nextAdmin;
    }

    /// @notice Returns the active 30-day period index.
    function currentPeriod() public view returns (uint64) {
        return uint64(block.timestamp / 30 days);
    }

    /// @notice Creates an empty category without setting a budget.
    function createCategory(bytes32 category) external onlyAdmin {
        _requireCategory(category);
        Budget storage budget = _budgets[category];
        if (budget.exists) return;
        budget.exists = true;
        budget.period = currentPeriod();
        _categories.push(category);
        categoryCount += 1;
        emit CategoryCreated(category);
    }

    /// @notice Sets the monthly budget for one category.
    function setBudget(bytes32 category, uint256 amount) external onlyAdmin {
        _setBudget(category, amount);
    }

    /// @notice Sets budgets for several categories in one transaction.
    function setBudgets(bytes32[] calldata categories_, uint256[] calldata amounts) external onlyAdmin {
        if (categories_.length != amounts.length) {
            revert LengthMismatch(categories_.length, amounts.length);
        }
        for (uint256 i = 0; i < categories_.length; i++) {
            _setBudget(categories_[i], amounts[i]);
        }
    }

    /// @notice Records a spend against a category for the current period.
    function spend(bytes32 category, uint256 amount) external onlyAdmin {
        _spend(category, amount, msg.sender);
    }

    /// @notice Records several spends in one transaction.
    function spendBatch(bytes32[] calldata categories_, uint256[] calldata amounts) external onlyAdmin {
        if (categories_.length != amounts.length) {
            revert LengthMismatch(categories_.length, amounts.length);
        }
        for (uint256 i = 0; i < categories_.length; i++) {
            _spend(categories_[i], amounts[i], msg.sender);
        }
    }

    /// @notice Returns the remaining amount for a category in the current period.
    function left(bytes32 category) public view returns (uint256) {
        Budget storage budget = _budgets[category];
        if (!budget.exists) revert UnknownCategory(category);
        if (budget.period != currentPeriod()) return budget.amount;
        return budget.amount - budget.spent;
    }

    /// @notice Returns the amount already spent in the current period.
    function spent(bytes32 category) external view returns (uint256) {
        Budget storage budget = _budgets[category];
        if (!budget.exists) revert UnknownCategory(category);
        if (budget.period != currentPeriod()) return 0;
        return budget.spent;
    }

    /// @notice Returns the configured amount and whether the category exists.
    function budgetOf(bytes32 category) external view returns (uint256 amount, uint256 spent_, uint64 period, bool exists) {
        Budget storage budget = _budgets[category];
        return (budget.amount, budget.spent, budget.period, budget.exists);
    }

    /// @notice Returns the category list in creation order.
    function categories() external view returns (bytes32[] memory) {
        return _categories;
    }

    /// @notice Returns true when the category can cover the requested amount now.
    function canSpend(bytes32 category, uint256 amount) external view returns (bool) {
        Budget storage budget = _budgets[category];
        if (!budget.exists) return false;
        uint256 available = budget.period == currentPeriod() ? budget.amount - budget.spent : budget.amount;
        return amount <= available;
    }

    function _setBudget(bytes32 category, uint256 amount) internal {
        _requireCategory(category);
        if (amount == 0) revert ZeroAmount();
        Budget storage budget = _budgets[category];
        if (!budget.exists) {
            budget.exists = true;
            budget.period = currentPeriod();
            _categories.push(category);
            categoryCount += 1;
            emit CategoryCreated(category);
        } else {
            _roll(budget, category);
        }
        budget.amount = amount;
        emit BudgetSet(category, amount, budget.period);
    }

    function _spend(bytes32 category, uint256 amount, address spender) internal {
        if (amount == 0) revert ZeroAmount();
        Budget storage budget = _budgets[category];
        if (!budget.exists) revert UnknownCategory(category);
        _roll(budget, category);
        uint256 available = budget.amount - budget.spent;
        if (amount > available) revert BudgetExceeded(category, amount, available);
        budget.spent += amount;
        emit Spent(category, spender, amount, budget.amount - budget.spent, budget.period);
    }

    function _roll(Budget storage budget, bytes32 category) internal {
        uint64 period = currentPeriod();
        if (budget.period == period) return;
        uint64 previousPeriod = budget.period;
        uint256 previousSpent = budget.spent;
        budget.period = period;
        budget.spent = 0;
        emit BudgetReset(category, previousPeriod, period, previousSpent);
    }

    function _requireCategory(bytes32 category) internal pure {
        if (category == bytes32(0)) revert UnknownCategory(category);
    }
}
