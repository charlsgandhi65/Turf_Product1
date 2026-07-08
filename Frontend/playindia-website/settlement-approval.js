// Settlement Approvals Data - will be populated from API
let settlementsData = {
    all: []
};

// API Base URL - use localhost:5002 for the super-admin Flask backend
const API_BASE_URL = 'http://localhost:5002';

// Fetch settlements from API
async function fetchSettlements() {
    try {
        const response = await fetch(`${API_BASE_URL}/api/settlements?status=pending`);
        
        if (!response.ok) {
            throw new Error(`HTTP error! status: ${response.status}`);
        }
        
        const data = await response.json();
        
        if (data.success && data.settlements) {
            // Transform API data to match frontend format
            settlementsData.all = data.settlements.map(settlement => ({
                id: settlement.id,
                settlementId: settlement.settlementId,
                ownerName: settlement.operatorName,
                operator: settlement.operatorName,
                operatorId: `OP-${settlement.operatorId}`,
                period: settlement.period,
                amount: settlement.amount,
                dueDate: settlement.dueDate,
                policy: settlement.settlementCycle || 'Platform Fee',
                status: settlement.approvalStatus?.toLowerCase() || 'pending',
                schedule: settlement.settlementCycle || 'Weekly',
                totalRevenue: settlement.amount + settlement.platformFee,
                platformFee: settlement.platformFee,
                transactionStatus: settlement.settlementStatus || 'Pending',
                numberOfPayments: settlement.numberOfPayments,
                periodStartDate: settlement.periodStartDate,
                periodEndDate: settlement.periodEndDate
            }));
            
            console.log('Fetched settlements:', settlementsData.all.length);
            return true;
        } else {
            console.error('Invalid API response:', data);
            return false;
        }
    } catch (error) {
        console.error('Error fetching settlements:', error);
        // Show error message to user
        const tbody = document.getElementById('settlementsTableBody');
        if (tbody) {
            tbody.innerHTML = `
                <tr>
                    <td colspan="9" style="text-align: center; padding: 40px; color: #EF4444;">
                        Failed to load settlements. Please try again later.
                    </td>
                </tr>
            `;
        }
        return false;
    }
}

// Approve settlement via API
async function approveSettlementAPI(settlementId) {
    try {
        const response = await fetch(`${API_BASE_URL}/api/settlements/${settlementId}/approve`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            }
        });
        
        if (!response.ok) {
            throw new Error(`HTTP error! status: ${response.status}`);
        }
        
        const data = await response.json();
        return data.success;
    } catch (error) {
        console.error('Error approving settlement:', error);
        return false;
    }
}

// Reject settlement via API
async function rejectSettlementAPI(settlementId, reason) {
    try {
        const response = await fetch(`${API_BASE_URL}/api/settlements/${settlementId}/reject`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ reason })
        });
        
        if (!response.ok) {
            throw new Error(`HTTP error! status: ${response.status}`);
        }
        
        const data = await response.json();
        return data.success;
    } catch (error) {
        console.error('Error rejecting settlement:', error);
        return false;
    }
}

let currentFilter = 'all';
let currentPolicy = 'all';
let currentSearchTerm = '';

// Initialize page
document.addEventListener('DOMContentLoaded', async function() {
    // Show loading state
    const tbody = document.getElementById('settlementsTableBody');
    if (tbody) {
        tbody.innerHTML = `
            <tr>
                <td colspan="9" style="text-align: center; padding: 40px; color: #6B7280;">
                    Loading settlements...
                </td>
            </tr>
        `;
    }
    
    // Fetch settlements from API
    const success = await fetchSettlements();
    
    if (success) {
        renderSettlementsTable(settlementsData.all);
    }
    
    setupEventListeners();
});

// Setup event listeners
function setupEventListeners() {
    // Time filter dropdown
    const filterButton = document.getElementById('timeFilterButton');
    const dropdown = document.getElementById('timeFilterDropdown');
    const dropdownContainer = document.querySelector('.time-filter-dropdown');
    
    console.log('=== SETUP EVENT LISTENERS ===');
    console.log('Filter button found:', !!filterButton);
    console.log('Dropdown found:', !!dropdown);
    
    if (filterButton && dropdown) {
        // Initialize dropdown as hidden
        dropdown.style.display = 'none';
        
        filterButton.addEventListener('click', function(e) {
            e.stopPropagation();
            e.preventDefault();
            
            console.log('=== BUTTON CLICKED ===');
            
            const isVisible = dropdown.style.display === 'flex';
            console.log('Is currently visible:', isVisible);
            
            if (isVisible) {
                dropdown.style.display = 'none';
                dropdown.classList.remove('show');
                if (dropdownContainer) dropdownContainer.classList.remove('open');
                console.log('Dropdown HIDDEN');
            } else {
                dropdown.style.display = 'flex';
                dropdown.classList.add('show');
                if (dropdownContainer) dropdownContainer.classList.add('open');
                console.log('Dropdown SHOWN');
                console.log('Dropdown style.display now:', dropdown.style.display);
            }
        });
        
        document.addEventListener('click', function(e) {
            if (!filterButton.contains(e.target) && !dropdown.contains(e.target)) {
                dropdown.style.display = 'none';
                dropdown.classList.remove('show');
                if (dropdownContainer) dropdownContainer.classList.remove('open');
            }
        });
    } else {
        console.error('ERROR: Could not find filter button or dropdown!');
    }
    
    const filterItems = document.querySelectorAll('#timeFilterDropdown .dropdown-item');
    filterItems.forEach(item => {
        item.addEventListener('click', function(e) {
            e.stopPropagation();
            
            filterItems.forEach(i => i.classList.remove('active'));
            this.classList.add('active');
            
            const filterText = this.textContent;
            document.getElementById('selectedTimeFilter').textContent = filterText;
            
            const filterValue = this.dataset.filter;
            currentFilter = filterValue;
            
            console.log('Filter selected:', filterValue);
            
            // Show/hide date range picker for custom filter
            const dateRangePicker = document.getElementById('dateRangePicker');
            if (filterValue === 'custom') {
                dateRangePicker.style.display = 'flex';
            } else {
                dateRangePicker.style.display = 'none';
                applyFilters();
            }
            
            // Hide dropdown using inline style
            dropdown.style.display = 'none';
            dropdown.classList.remove('show');
            if (dropdownContainer) dropdownContainer.classList.remove('open');
        });
    });
    
    // Custom date range inputs
    const startDateInput = document.getElementById('startDate');
    const endDateInput = document.getElementById('endDate');
    
    if (startDateInput && endDateInput) {
        startDateInput.addEventListener('change', function() {
            if (endDateInput.value) {
                applyFilters();
            }
        });
        
        endDateInput.addEventListener('change', function() {
            if (startDateInput.value) {
                applyFilters();
            }
        });
    }
    
    // Policy filter
    const policyFilter = document.getElementById('policyFilter');
    if (policyFilter) {
        policyFilter.addEventListener('change', function() {
            currentPolicy = this.value;
            applyFilters();
        });
    }
    
    // Search input
    const searchInput = document.getElementById('searchInput');
    if (searchInput) {
        searchInput.addEventListener('input', function() {
            currentSearchTerm = this.value.toLowerCase();
            applyFilters();
        });
    }
    
    // City Wise button
    const cityWiseButton = document.getElementById('cityWiseButton');
    if (cityWiseButton) {
        cityWiseButton.addEventListener('click', function() {
            // Navigate to city-wise settlements view
            window.location.href = 'settlement-cityapproval.html';
        });
    }
    
    // Rejected Settlements button
    const rejectedButton = document.getElementById('rejectedButton');
    if (rejectedButton) {
        rejectedButton.addEventListener('click', function() {
            // Navigate to rejected settlements view
            window.location.href = 'rejected-settlements.html';
        });
    }
    
    // Select all checkbox
    const selectAll = document.getElementById('selectAll');
    if (selectAll) {
        selectAll.addEventListener('change', function() {
            const checkboxes = document.querySelectorAll('.row-checkbox');
            checkboxes.forEach(checkbox => {
                checkbox.checked = this.checked;
            });
        });
    }
}

// Apply filters
function applyFilters() {
    console.log('=== APPLYING FILTERS ===');
    console.log('Current filter:', currentFilter);
    
    let data = settlementsData.all;
    
    // Filter by time period
    if (currentFilter !== 'all') {
        const now = new Date();
        let startDate;
        let endDate = now;
        
        switch (currentFilter) {
            case 'week':
                startDate = new Date(now);
                startDate.setDate(now.getDate() - 7);
                break;
            case 'month':
                startDate = new Date(now);
                startDate.setMonth(now.getMonth() - 1);
                break;
            case 'year':
                startDate = new Date(now);
                startDate.setFullYear(now.getFullYear() - 1);
                break;
            case 'custom':
                const startInput = document.getElementById('startDate');
                const endInput = document.getElementById('endDate');
                console.log('Custom range - Start:', startInput?.value, 'End:', endInput?.value);
                if (startInput && endInput && startInput.value && endInput.value) {
                    startDate = new Date(startInput.value);
                    endDate = new Date(endInput.value);
                    // Set endDate to end of day
                    endDate.setHours(23, 59, 59, 999);
                    console.log('Parsed dates - Start:', startDate, 'End:', endDate);
                } else {
                    startDate = null;
                }
                break;
            default:
                startDate = null;
        }
        
        if (startDate) {
            console.log('Filtering from', startDate, 'to', endDate);
            data = data.filter(item => {
                const itemDate = new Date(item.dueDate);
                const matches = itemDate >= startDate && itemDate <= endDate;
                console.log('Item', item.id, 'date:', item.dueDate, 'matches:', matches);
                return matches;
            });
            console.log('Filtered results:', data.length);
        }
    }
    
    // Filter by policy
    if (currentPolicy !== 'all') {
        const policyMap = {
            'platform-fee': 'Platform Fee',
            'percentage': 'Percentage Commission',
            'monthly-rent': 'Monthly Rent'
        };
        data = data.filter(item => item.policy === policyMap[currentPolicy]);
    }
    
    // Filter by search term
    if (currentSearchTerm) {
        data = data.filter(item => 
            item.id.toLowerCase().includes(currentSearchTerm) ||
            item.ownerName.toLowerCase().includes(currentSearchTerm) ||
            item.operator.toLowerCase().includes(currentSearchTerm)
        );
    }
    
    renderSettlementsTable(data);
}

// Render settlements table
function renderSettlementsTable(data) {
    const tbody = document.getElementById('settlementsTableBody');
    
    if (data.length === 0) {
        tbody.innerHTML = `
            <tr>
                <td colspan="9" style="text-align: center; padding: 40px; color: #9CA3AF;">
                    No settlements found
                </td>
            </tr>
        `;
        return;
    }
    
    tbody.innerHTML = data.map(settlement => `
        <tr>
            <td>
                <input type="checkbox" class="row-checkbox checkbox-input"/>
            </td>
            <td style="color: #1F2937; font-weight: 500;">${settlement.id}</td>
            <td>
                <div style="font-weight: 500; color: #1F2937;">${settlement.ownerName}</div>
                <div style="font-size: 13px; color: #9CA3AF;">${settlement.operatorId}</div>
            </td>
            <td style="color: #4B5563;">${settlement.period || 'N/A'}</td>
            <td style="color: #1F2937; font-weight: 600;">₹${settlement.amount.toLocaleString('en-IN')}</td>
            <td style="color: #4B5563;">${settlement.dueDate || 'N/A'}</td>
            <td>
                <span class="policy-badge ${getPolicyClass(settlement.policy)}">${settlement.policy}</span>
            </td>
            <td>
                <div style="display: flex; flex-direction: column; gap: 8px;">
                    <button class="approve-button" onclick="approveSettlement('${settlement.id}')" style="padding: 4px 12px; background-color: #D1FAE5; color: #065F46; border: none; border-radius: 6px; font-size: 12px; font-weight: 500; cursor: pointer; transition: all 0.2s ease;" onmouseover="this.style.backgroundColor='#A7F3D0'" onmouseout="this.style.backgroundColor='#D1FAE5'">Approve</button>
                    <button class="reject-button" onclick="rejectSettlement('${settlement.id}')" style="padding: 4px 12px; background-color: #FEE2E2; color: #991B1B; border: none; border-radius: 6px; font-size: 12px; font-weight: 500; cursor: pointer; transition: all 0.2s ease;" onmouseover="this.style.backgroundColor='#FECACA'" onmouseout="this.style.backgroundColor='#FEE2E2'">Reject</button>
                </div>
            </td>
            <td>
                <button class="details-link" onclick="viewDetails('${settlement.id}')">Details</button>
            </td>
        </tr>
    `).join('');
}

// Get policy badge class
function getPolicyClass(policy) {
    const policyClasses = {
        'Platform Fee': 'policy-platform',
        'Percentage Commission': 'policy-percentage',
        'Monthly Rent': 'policy-rent'
    };
    return policyClasses[policy] || '';
}

// View settlement details (placeholder)
function viewDetails(settlementId) {
    // Find the settlement in all data
    let settlement = null;
    const allData = settlementsData.all;
    
    for (let i = 0; i < allData.length; i++) {
        if (allData[i].id === settlementId) {
            settlement = allData[i];
            break;
        }
    }
    
    if (!settlement) {
        console.log('Settlement not found:', settlementId);
        return;
    }
    
    // Populate modal with settlement details
    document.getElementById('modalAmount').textContent = `₹${settlement.amount.toLocaleString('en-IN')}`;
    document.getElementById('modalOperator').textContent = settlement.ownerName;
    document.getElementById('modalOperatorId').textContent = settlement.operator;
    document.getElementById('modalPeriod').textContent = settlement.period;
    document.getElementById('modalDueDate').textContent = settlement.dueDate;
    document.getElementById('modalPolicy').textContent = settlement.policy;
    document.getElementById('modalSchedule').textContent = settlement.schedule;
    document.getElementById('modalTotalRevenue').textContent = `₹${settlement.totalRevenue.toLocaleString('en-IN')}`;
    document.getElementById('modalPlatformFee').textContent = `- ₹${settlement.platformFee.toLocaleString('en-IN')}`;
    document.getElementById('modalNetPayout').textContent = `₹${settlement.amount.toLocaleString('en-IN')}`;
    document.getElementById('modalTransactionStatus').textContent = settlement.transactionStatus;
    
    // Show modal
    const modal = document.getElementById('settlementModal');
    modal.style.display = 'flex';
    
    // Add click outside to close
    modal.onclick = function(event) {
        if (event.target === modal) {
            closeModal();
        }
    };
}

// Close modal
function closeModal() {
    document.getElementById('settlementModal').style.display = 'none';
}

// Reject settlement - opens modal
let currentRejectionId = null;

function rejectSettlement(settlementId) {
    // Find the settlement in all data
    let settlement = null;
    const allData = settlementsData.all;
    
    for (let i = 0; i < allData.length; i++) {
        if (allData[i].id === settlementId) {
            settlement = allData[i];
            break;
        }
    }
    
    if (!settlement) {
        console.log('Settlement not found:', settlementId);
        return;
    }
    
    // Store current rejection ID
    currentRejectionId = settlementId;
    
    // Populate modal with settlement info
    document.getElementById('rejectionSettlementId').textContent = settlementId;
    document.getElementById('rejectionOperator').textContent = settlement.ownerName;
    document.getElementById('rejectionReason').value = '';
    
    // Show modal
    const modal = document.getElementById('rejectionModal');
    modal.style.display = 'flex';
    
    // Add click outside to close
    modal.onclick = function(event) {
        if (event.target === modal) {
            closeRejectionModal();
        }
    };
}

// Close rejection modal
function closeRejectionModal() {
    document.getElementById('rejectionModal').style.display = 'none';
    currentRejectionId = null;
}

// Submit rejection
async function submitRejection() {
    const reason = document.getElementById('rejectionReason').value.trim();
    
    if (!reason) {
        alert('Please provide a reason for rejection.');
        return;
    }
    
    if (!currentRejectionId) {
        alert('Error: No settlement selected.');
        return;
    }
    
    // Find the settlement data to get the numeric ID
    let settlement = null;
    const allData = settlementsData.all;
    
    for (let i = 0; i < allData.length; i++) {
        if (allData[i].id === currentRejectionId) {
            settlement = allData[i];
            break;
        }
    }
    
    if (!settlement) {
        alert('Error: Settlement not found.');
        return;
    }
    
    // Get the numeric settlement ID for API call
    const numericId = settlement.settlementId || currentRejectionId.replace('SET-', '');
    
    // Call API to reject settlement
    const success = await rejectSettlementAPI(numericId, reason);
    
    if (success) {
        // Remove the rejected settlement from local data
        settlementsData.all = settlementsData.all.filter(item => item.id !== currentRejectionId);
        
        // Close modal
        closeRejectionModal();
        
        // Show success message
        alert(`Settlement ${currentRejectionId} has been rejected successfully.`);
        
        // Refresh the table
        applyFilters();
    } else {
        alert('Failed to reject settlement. Please try again.');
    }
}

// Approve settlement
async function approveSettlement(settlementId) {
    // Find the settlement data to get the numeric ID
    let settlement = null;
    const allData = settlementsData.all;
    
    for (let i = 0; i < allData.length; i++) {
        if (allData[i].id === settlementId) {
            settlement = allData[i];
            break;
        }
    }
    
    if (!settlement) {
        alert('Error: Settlement not found.');
        return;
    }
    
    // Confirm approval
    if (!confirm(`Are you sure you want to approve settlement ${settlementId}?`)) {
        return;
    }
    
    // Get the numeric settlement ID for API call
    const numericId = settlement.settlementId || settlementId.replace('SET-', '');
    
    // Call API to approve settlement
    const success = await approveSettlementAPI(numericId);
    
    if (success) {
        // Remove the approved settlement from local data
        settlementsData.all = settlementsData.all.filter(item => item.id !== settlementId);
        
        // Show success message
        alert(`Settlement ${settlementId} has been approved successfully.`);
        
        // Refresh the table
        applyFilters();
    } else {
        alert('Failed to approve settlement. Please try again.');
    }
}

// Close modal on Escape key
document.addEventListener('keydown', function(event) {
    if (event.key === 'Escape') {
        closeModal();
        closeRejectionModal();
    }
});

// NOTE: Time filter dropdown is handled in setupEventListeners() function above










