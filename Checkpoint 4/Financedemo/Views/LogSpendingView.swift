import SwiftUI

// MARK: - Log Spending Screen - ADD NEW EXPENSES
struct LogSpendingView: View {
    @ObservedObject var dataManager: BudgetDataManager
    @Binding var showingCustomNumberPad: Bool
    @Binding var expenseAmount: String
    @StateObject private var categoryManager = CategoryManager()
    @State private var expenseNote: String = ""    // User input for expense description
    @State private var selectedCategory: CustomCategory? // Selected expense category
    @State private var showingAlert = false        // Controls alert display
    @State private var alertMessage = ""           // Alert message text
    @State private var showElements = false        // Controls entrance animations
    @State private var showingToast = false        // Controls toast notification
    @State private var toastMessage = ""           // Toast message text
    @State private var addedAmountForNotification = ""  // Amount for notification display
    @State private var showingCategoryManagement = false
    @State private var showingAddCategory = false
    @State private var selectedExpenseForDetail: Expense? = nil
    @State private var showingCategoryDetail = false
    @State private var selectedCategoryForDetail: CustomCategory?
    @State private var isAddingExpense = false             // Controls add button animation
    @State private var lastExpenseCount = 0               // Track expense count for animation
    @State private var showAllCategories = false          // Controls category expansion
    @FocusState private var descriptionFieldFocused: Bool // Focus state for description field
    @State private var selectedRecurrenceType: RecurrenceType = .singleTime // Recurring expense type
    @State private var isRecurring = false // Toggle between single-time and recurring
    @State private var showRecurringOptions = false // Controls recurring options visibility
    @State private var selectedDayOfWeek = 1 // For weekly recurring (1=Sunday)
    @State private var selectedDayOfMonth = 1 // For monthly recurring (1-31)
    @State private var selectedMonthOfYear = 1 // For yearly recurring (1-12)

    // Computed properties for category filtering
    private var starredCategories: [CustomCategory] {
        categoryManager.allCategories.filter { $0.isStarred }
    }

    private var categoriesToShow: [CustomCategory] {
        if showAllCategories {
            return categoryManager.allCategories
        } else {
            let starred = starredCategories
            return starred.isEmpty ? Array(categoryManager.allCategories.prefix(5)) : starred
        }
    }

    private var hasMoreCategories: Bool {
        let starred = starredCategories
        if starred.isEmpty {
            return categoryManager.allCategories.count > 5
        } else {
            return categoryManager.allCategories.count > starred.count
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 20) {
                // === TOP SPACING ===
                Color.clear.frame(height: 80) // Space for fixed logo
                
                // === HEADER SECTION ===
                VStack(spacing: 20) {
                    // Dollar sign icon (edit color with colDollarIcon)
                    Image(systemName: "dollarsign.circle.fill")
                        .font(.system(size: 50, weight: .bold))
                        .foregroundColor(.colDollarIcon)
                        .opacity(showElements ? 1.0 : 0.0)
                        .scaleEffect(showElements ? 1.0 : 0.8)
                        .animation(.easeOut(duration: 0.4), value: showElements)
                        
                    // Main heading
                    Text("Log an Expense")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.colPrimaryText)
                    
                    // Remaining budget display (edit color with colRemainingText)
                    if let budget = dataManager.budget {
                        Text("Remaining: \(dataManager.remainingAmount.formattedCurrency())")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.colRemainingText)
                    }
                }
                
            // === INPUT CARDS SECTION WITH STAGGERED ENTRANCE ===
            VStack(spacing: 25) {
                // === EXPENSE CATEGORY SELECTION ===
                VStack(alignment: .leading, spacing: 15) {
                    // Category header with 3-lines button
                    HStack {
                        Text("Category")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.colPrimaryText)
                        
                        Spacer()
                        
                        // 3-lines toggle button for manage categories
                        Button(action: {
                            hideKeyboard()
                            showingCategoryManagement = true
                        }) {
                            Image(systemName: "line.horizontal.3")
                                .font(.title3)
                                .foregroundColor(.colAccent)
                        }
                        .opacity(showElements ? 1.0 : 0.0)
                        .animation(.easeOut(duration: 0.5).delay(0.2), value: showElements)
                    }
                    
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
                        // Display categories (starred first, or all if expanded)
                        ForEach(categoriesToShow, id: \.id) { category in
                            Button(action: {
                                hideKeyboard()
                                withAnimation(.easeInOut(duration: 0.4)) {
                                    selectedCategory = category
                                }
                            }) {
                                VStack(spacing: 6) {
                                    ZStack {
                                        Image(systemName: category.icon)
                                            .font(.title2)
                                            .foregroundColor(selectedCategory?.id == category.id ? .white : category.color)
                                        
                                        // Star indicator for starred categories
                                        if category.isStarred {
                                            VStack {
                                                HStack {
                                                    Spacer()
                                                    Image(systemName: "star.fill")
                                                        .font(.system(size: 8))
                                                        .foregroundColor(.yellow)
                                                }
                                                Spacer()
                                            }
                                        }
                                    }
                                    .frame(height: 28)
                                    
                                    Text(category.name.count > 14 ? String(category.name.prefix(14)) + "..." : category.name)
                                        .font(.caption2)
                                        .fontWeight(.medium)
                                        .foregroundColor(selectedCategory?.id == category.id ? .white : .colPrimaryText)
                                        .multilineTextAlignment(.center)
                                        .lineLimit(1)
                                        .frame(height: 16)
                                }
                                .frame(width: 95, height: 70)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(selectedCategory?.id == category.id ? category.color : category.color.opacity(0.1))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(selectedCategory?.id == category.id ? category.color : Color.clear, lineWidth: 2)
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                            .transition(.asymmetric(
                                insertion: .move(edge: .leading).combined(with: .opacity).combined(with: .scale(scale: 0.95)),
                                removal: .move(edge: .trailing).combined(with: .opacity).combined(with: .scale(scale: 0.95))
                            ))
                            .animation(.spring(response: 0.6, dampingFraction: 0.8), value: categoryManager.allCategories.map { $0.isStarred })
                        }
                        
                        // Add new category button with + icon - only show when expanded
                        if showAllCategories {
                            Button(action: {
                                hideKeyboard()
                                showingAddCategory = true
                            }) {
                                VStack(spacing: 6) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(.colAccent)
                                        .frame(height: 28)

                                    Text("Add New")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(.colPrimaryText)
                                        .multilineTextAlignment(.center)
                                        .lineLimit(1)
                                        .frame(height: 16)
                                }
                                .frame(width: 100, height: 70)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.colAccent.opacity(0.1))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.colAccent.opacity(0.3), lineWidth: 1)
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }

                        // Show expand/collapse button if there are more categories
                        if hasMoreCategories {
                            Button(action: {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    showAllCategories.toggle()
                                }
                            }) {
                                VStack(spacing: 6) {
                                    Image(systemName: showAllCategories ? "chevron.up.circle.fill" : "chevron.down.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(.colAccent)
                                        .frame(height: 28)

                                    Text(showAllCategories ? "Show Less" : "Show More")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(.colPrimaryText)
                                        .multilineTextAlignment(.center)
                                        .lineLimit(1)
                                        .frame(height: 16)
                                }
                                .frame(width: 100, height: 70)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.colSecondaryText.opacity(0.1))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.colSecondaryText.opacity(0.3), lineWidth: 1)
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.colCardBackground)
                        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                )
                .opacity(showElements ? 1.0 : 0.0)
                .offset(y: showElements ? 0 : 20)
                .animation(.easeOut(duration: 0.5).delay(0.2), value: showElements)

                // === EXPENSE TYPE CARD ===
                ExpenseTypeCard(
                    selectedRecurrenceType: $selectedRecurrenceType,
                    isRecurring: $isRecurring,
                    selectedDayOfWeek: $selectedDayOfWeek,
                    selectedDayOfMonth: $selectedDayOfMonth,
                    selectedMonthOfYear: $selectedMonthOfYear
                )
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.colCardBackground)
                        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                )
                .opacity(showElements ? 1.0 : 0.0)
                .offset(y: showElements ? 0 : 20)
                .animation(.easeOut(duration: 0.5).delay(0.22), value: showElements)

                // === EXPENSE AMOUNT CARD ===
                VStack(alignment: .leading, spacing: 15) {
                    // Card title
                    Text("Amount $")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.colPrimaryText)

                    // Amount display button
                    Button(action: {
                        hideKeyboard()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            showingCustomNumberPad = true
                        }
                    }) {
                        HStack {
                            Text(expenseAmount.isEmpty ? "0.00" : expenseAmount)
                                .font(.callout)
                                .foregroundColor(expenseAmount.isEmpty ? .colSecondaryText : .colPrimaryText)
                                .lineLimit(1)

                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.colInputBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.colAccent.opacity(0.3), lineWidth: 1.5)
                                )
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.colCardBackground)
                        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                )
                .opacity(showElements ? 1.0 : 0.0)
                .offset(y: showElements ? 0 : 20)
                .animation(.easeOut(duration: 0.5).delay(0.25), value: showElements)

                // === EXPENSE DESCRIPTION CARD ===
                BudgetInputCard(
                    title: "Item Description",
                    placeholder: "e.g., Lunch, Movie ticket",
                    text: $expenseNote,
                    keyboardType: .default,
                    onTap: {
                        descriptionFieldFocused = true
                    }
                )
                .focused($descriptionFieldFocused)
                .opacity(showElements ? 1.0 : 0.0)
                .offset(y: showElements ? 0 : 20)
                .animation(.easeOut(duration: 0.5).delay(0.4), value: showElements)
                .id("descriptionField")
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                            proxy.scrollTo("descriptionField", anchor: .top)
                        }
                    }
                }

            }
            
            // === ADD EXPENSE BUTTON WITH SMOOTH ANIMATIONS ===
            Button(action: addExpenseAction) {
                addExpenseButtonContent
            }
            .disabled(expenseAmount.isEmpty || isAddingExpense)
            .opacity(showElements ? 1.0 : 0.0)
            .offset(y: showElements ? 0 : 20)
            .animation(.easeOut(duration: 0.5).delay(0.45), value: showElements)
            
            
            // Add bottom padding for safe scrolling
            Color.clear.frame(height: 100)
            }
            .padding(.horizontal)
            }
        }
        .background(Color.colBackground.ignoresSafeArea(.container, edges: .top))
        .onTapGesture {
            hideKeyboard()
        }
        .overlay(
            // Modern success notification
            VStack {
                if showingToast {
                    ModernNotificationView(
                        message: toastMessage,
                        amount: addedAmountForNotification
                    )
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.8).combined(with: .opacity).combined(with: .move(edge: .top)),
                        removal: .scale(scale: 0.9).combined(with: .opacity).combined(with: .move(edge: .top))
                    ))
                }
                
                Spacer()
            }
            .padding(.top, 100)
        )
        .onAppear {
            showElements = false
            // Reset state
            selectedExpenseForDetail = nil
            selectedCategoryForDetail = nil
            
            withAnimation {
                showElements = true
            }
        }
        .onDisappear {
            showElements = false
            // Reset to collapsed state when leaving the page
            showAllCategories = false
            // Reset number pad state
            showingCustomNumberPad = false
            expenseAmount = ""
        }
        .alert("Invalid Amount", isPresented: $showingAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
                .foregroundColor(.colPrimaryText)
        }
        .sheet(isPresented: $showingCategoryManagement) {
            ZStack {
                Color.colBackground.ignoresSafeArea(.all)
                CategoryManagementView(categoryManager: categoryManager, dataManager: dataManager)
            }
        }
        .sheet(isPresented: $showingAddCategory) {
            ZStack {
                Color.colBackground.ignoresSafeArea(.all)
                CategoryEditView(
                    categoryManager: categoryManager,
                    existingCategory: nil,
                    isPresented: $showingAddCategory
                )
            }
        }
        .sheet(item: $selectedExpenseForDetail, onDismiss: {
            selectedExpenseForDetail = nil
        }) { expense in
            ZStack {
                Color.colBackground.ignoresSafeArea(.all)
                ExpenseDetailView(dataManager: dataManager, expense: expense)
            }
        }
        .fullScreenCover(isPresented: $showingCategoryDetail, onDismiss: {
            selectedCategoryForDetail = nil
        }) {
            CategoryDetailView(dataManager: dataManager, initialCategory: selectedCategoryForDetail)
        }
    }
    
    // === COMPUTED PROPERTIES FOR BUTTON ===
    private var addExpenseButtonContent: some View {
        HStack {
            if isAddingExpense {
                SwiftUI.ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(0.8)
                    .transition(.scale.combined(with: .opacity))
            }
            
            Text(isAddingExpense ? "Adding..." : "Add Expense")
                .font(.headline)
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            LinearGradient(
                gradient: Gradient(colors: [.colGradient2, .colGradient1]),
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .cornerRadius(12)
        .scaleEffect(isAddingExpense ? 0.95 : 1.0)
        .animation(.easeInOut(duration: 0.1), value: isAddingExpense)
    }
    
    private func addExpenseAction() {
        hideKeyboard()
        withAnimation(.easeInOut(duration: 0.1)) {
            isAddingExpense = true
        }
        
        // Slight delay for visual feedback, then add expense
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            logExpense()
        }
    }
    
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    // === EXPENSE VALIDATION AND LOGGING ===
    private func logExpense() {
        // Validate amount is a positive number
        guard let amount = Double(expenseAmount), amount > 0 else {
            alertMessage = "Please enter a valid amount greater than $0"
            showingAlert = true
            return
        }
        
        // Validate category is selected
        guard let category = selectedCategory else {
            alertMessage = "Please select a category"
            showingAlert = true
            return
        }
        
        // Add expense based on recurrence type
        if isRecurring && selectedRecurrenceType != .singleTime {
            // Add recurring expense
            let recurringExpense = RecurringExpense(
                amount: amount,
                note: expenseNote,
                customCategory: category,
                recurrenceType: selectedRecurrenceType
            )
            dataManager.addRecurringExpense(recurringExpense)

            // Also add the first occurrence as a regular expense
            dataManager.addExpense(amount, note: expenseNote, customCategory: category)
        } else {
            // Add regular expense
            dataManager.addExpense(amount, note: expenseNote, customCategory: category)
        }

        // Store the amount for the notification before clearing
        let addedAmount = String(format: "%.2f", amount)

        // Clear input fields after successful entry
        withAnimation(.easeInOut(duration: 0.3)) {
            expenseAmount = ""
            expenseNote = ""
            selectedCategory = categoryManager.allCategories.first
            isRecurring = false // Reset to single-time
            showRecurringOptions = false
            selectedRecurrenceType = .singleTime
            selectedDayOfWeek = 1
            selectedDayOfMonth = 1
            selectedMonthOfYear = 1
            isAddingExpense = false // Reset button state
        }
        
        // Show success toast with haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        toastMessage = "Expense Added Successfully!"
        addedAmountForNotification = addedAmount
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            showingToast = true
        }
        
        // Auto-dismiss toast after 2.5 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation(.easeInOut(duration: 0.4)) {
                showingToast = false
            }
        }
    }
}

// MARK: - Preview
#if DEBUG
struct LogSpendingView_Previews: PreviewProvider {
    static var previews: some View {
        let dataManager = BudgetDataManager()
        dataManager.budget = Budget(amount: 100.0, period: .weekly, dateCreated: Date())
        return LogSpendingView(
            dataManager: dataManager,
            showingCustomNumberPad: .constant(false),
            expenseAmount: .constant("")
        )
            .previewDisplayName("Log Spending Screen")
    }
}
#endif

// MARK: - Modern Notification View
struct ModernNotificationView: View {
    let message: String
    let amount: String
    @State private var checkmarkScale: CGFloat = 0
    @State private var checkmarkRotation: Double = 0
    @State private var shimmerOffset: CGFloat = -200
    
    var body: some View {
        HStack(spacing: 16) {
            // Animated success icon
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.green.opacity(0.8),
                                Color.green
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 50, height: 50)
                    .shadow(color: .green.opacity(0.3), radius: 8, x: 0, y: 4)
                
                Image(systemName: "checkmark")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .scaleEffect(checkmarkScale)
                    .rotationEffect(.degrees(checkmarkRotation))
            }
            
            // Content
            VStack(alignment: .leading, spacing: 6) {
                Text(message)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(.colPrimaryText)
                
                HStack(spacing: 4) {
                    Text("$\(amount)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.green)
                    
                    Text("added to your expenses")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.colSecondaryText)
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .background(
            ZStack {
                // Main background
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.colCardBackground)
                    .shadow(color: .black.opacity(0.12), radius: 20, x: 0, y: 8)
                
                // Shimmer effect
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.clear,
                                Color.white.opacity(0.3),
                                Color.clear
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .offset(x: shimmerOffset)
                    .mask(
                        RoundedRectangle(cornerRadius: 16)
                    )
                
                // Border accent
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.green.opacity(0.3),
                                Color.green.opacity(0.1)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
        )
        .padding(.horizontal, 20)
        .onAppear {
            // Animate checkmark
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.1)) {
                checkmarkScale = 1.0
            }
            
            withAnimation(.easeInOut(duration: 0.3).delay(0.2)) {
                checkmarkRotation = 360
            }
            
            // Shimmer animation
            withAnimation(.easeInOut(duration: 1.2).delay(0.3)) {
                shimmerOffset = 400
            }
        }
    }

    // Helper functions for scheduling
    private func dayName(for day: Int) -> String {
        let days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        return days[day - 1]
    }

    private func monthName(for month: Int) -> String {
        let months = ["January", "February", "March", "April", "May", "June",
                      "July", "August", "September", "October", "November", "December"]
        return months[month - 1]
    }
}

// MARK: - Expense Type Card Component
struct ExpenseTypeCard: View {
    @Binding var selectedRecurrenceType: RecurrenceType
    @Binding var isRecurring: Bool
    @Binding var selectedDayOfWeek: Int
    @Binding var selectedDayOfMonth: Int
    @Binding var selectedMonthOfYear: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            // Card title
            Text("Expense Type")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.colPrimaryText)

            // Expense type dropdown
            Menu {
                ForEach(RecurrenceType.allCases, id: \.self) { type in
                    Button(action: {
                        selectedRecurrenceType = type
                        isRecurring = type != .singleTime
                    }) {
                        HStack {
                            Text(type.displayText)
                            if selectedRecurrenceType == type {
                                Spacer()
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text(selectedRecurrenceType.displayText)
                        .font(.callout)
                        .foregroundColor(.colPrimaryText)

                    Spacer()

                    Image(systemName: "chevron.down")
                        .font(.caption2)
                        .foregroundColor(.colSecondaryText)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.colInputBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.colAccent.opacity(0.3), lineWidth: 1.5)
                        )
                )
            }
            .buttonStyle(PlainButtonStyle())

            // Scheduling dropdown (when not "Once")
            if selectedRecurrenceType != .singleTime {
                HStack {
                    Text(schedulingLabel)
                        .font(.callout)
                        .foregroundColor(.colPrimaryText)

                    Spacer()

                    Menu {
                        ForEach(schedulingOptions, id: \.0) { value, label in
                            Button(action: {
                                setSchedulingValue(value)
                            }) {
                                HStack {
                                    Text(label)
                                    if currentSchedulingValue == value {
                                        Spacer()
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack {
                            Text(currentSchedulingLabel)
                                .font(.callout)
                                .foregroundColor(.colPrimaryText)

                            Image(systemName: "chevron.down")
                                .font(.caption2)
                                .foregroundColor(.colSecondaryText)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.colInputBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.colAccent.opacity(0.3), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .opacity))
            }
        }
    }

    // Helper computed properties for scheduling
    private var schedulingLabel: String {
        switch selectedRecurrenceType {
        case .weekly: return "Day:"
        case .monthly: return "Day:"
        case .yearly: return "Month:"
        default: return ""
        }
    }

    private var schedulingOptions: [(Int, String)] {
        switch selectedRecurrenceType {
        case .weekly:
            return Array(1...7).map { ($0, dayName(for: $0)) }
        case .monthly:
            return Array(1...31).map { ($0, "\($0)") }
        case .yearly:
            return Array(1...12).map { ($0, monthName(for: $0)) }
        default:
            return []
        }
    }

    private var currentSchedulingValue: Int {
        switch selectedRecurrenceType {
        case .weekly: return selectedDayOfWeek
        case .monthly: return selectedDayOfMonth
        case .yearly: return selectedMonthOfYear
        default: return 1
        }
    }

    private var currentSchedulingLabel: String {
        switch selectedRecurrenceType {
        case .weekly: return dayName(for: selectedDayOfWeek)
        case .monthly: return "\(selectedDayOfMonth)"
        case .yearly: return monthName(for: selectedMonthOfYear)
        default: return ""
        }
    }

    private func setSchedulingValue(_ value: Int) {
        switch selectedRecurrenceType {
        case .weekly: selectedDayOfWeek = value
        case .monthly: selectedDayOfMonth = value
        case .yearly: selectedMonthOfYear = value
        default: break
        }
    }

    private func dayName(for day: Int) -> String {
        let days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        return days[day - 1]
    }

    private func monthName(for month: Int) -> String {
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
                      "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        return months[month - 1]
    }
}

// MARK: - Scheduling Options Component
struct SchedulingOptionsView: View {
    let selectedRecurrenceType: RecurrenceType
    @Binding var selectedDayOfWeek: Int
    @Binding var selectedDayOfMonth: Int
    @Binding var selectedMonthOfYear: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch selectedRecurrenceType {
            case .weekly:
                Picker("Day", selection: $selectedDayOfWeek) {
                    ForEach(1...7, id: \.self) { day in
                        Text(dayName(for: day)).tag(day)
                    }
                }

            case .monthly:
                Picker("Day", selection: $selectedDayOfMonth) {
                    ForEach(1...31, id: \.self) { day in
                        Text("\(day)").tag(day)
                    }
                }

            case .yearly:
                Picker("Month", selection: $selectedMonthOfYear) {
                    ForEach(1...12, id: \.self) { month in
                        Text(monthName(for: month)).tag(month)
                    }
                }

            default:
                EmptyView()
            }
        }
        .padding(.top, 4)
    }

    private func dayName(for day: Int) -> String {
        let days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        return days[day - 1]
    }

    private func monthName(for month: Int) -> String {
        let months = ["January", "February", "March", "April", "May", "June",
                      "July", "August", "September", "October", "November", "December"]
        return months[month - 1]
    }
}
