import SwiftUI

struct CategorySettings: View {
   @ObservedObject private var categoryManager = CategoryManager.shared
   @ObservedObject private var appManager = AppManager.shared
   
   @State private var newCategoryName = ""
   @State private var deletedCategory: Category?
   @State private var selectedCategory: Category?
   @State private var editedName: String = ""
   
   var body: some View {
      Group {
         SettingsCard(L10n.createCategory) {
            HStack(spacing: 8) {
               TextField(L10n.categoryName, text: $newCategoryName)
                  .textFieldStyle(.roundedBorder)
                  .onSubmit(addCategory)
               SettingsButton(L10n.addButton, action: addCategory)
                  .disabled(trimmed(newCategoryName).isEmpty)
            }
         }
         SettingsCard(L10n.manageCategories) {
            if categoryManager.categories.isEmpty {
               Text(L10n.noCategories)
                  .font(.system(size: 13))
                  .foregroundStyle(SettingsStyle.secondary)
            }
            ForEach(Array(categoryManager.categories.enumerated()), id: \.element.id) { index, category in
               if selectedCategory?.id == category.id {
                  editRow
               } else {
                  row(category, at: index)
               }
            }
         }
         SettingsFootnote(L10n.categoriesDescription)
      }
      .alert(L10n.deleteCategoryTitle, isPresented: Binding(get: { deletedCategory != nil }, set: { if !$0 { deletedCategory = nil } }), presenting: deletedCategory) { category in
         Button(L10n.cancel, role: .cancel) {}
         Button(L10n.deleteCategory, role: .destructive) { categoryManager.deleteCategory(category: category) }
      } message: { _ in
         Text(L10n.deleteCategoryMessage)
      }
   }
   
   private var editRow: some View {
      HStack(spacing: 8) {
         TextField(L10n.categoryName, text: $editedName)
            .textFieldStyle(.roundedBorder)
            .onSubmit(saveEdit)
         SettingsButton(L10n.ok, action: saveEdit)
         SettingsButton(L10n.cancel) { selectedCategory = nil }
      }
   }

   private func row(_ category: Category, at index: Int) -> some View {
      HStack(spacing: 6) {
         Text(category.name.isEmpty ? L10n.untitledCategory : category.name)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(SettingsStyle.text)
         Text(verbatim: "\(category.appPaths.count)")
            .font(.system(size: 11).monospacedDigit())
            .foregroundStyle(SettingsStyle.secondary)
         Spacer()
         SettingsIconButton(L10n.moveUp, symbol: "chevron.up") { move(index, by: -1) }
            .disabled(index == 0)
         SettingsIconButton(L10n.moveDown, symbol: "chevron.down") { move(index, by: 1) }
            .disabled(index == categoryManager.categories.count - 1)
         SettingsIconButton(L10n.rename, symbol: "pencil") {
            selectedCategory = category
            editedName = category.name
         }
         SettingsIconButton(L10n.deleteCategory, symbol: "trash", color: SettingsStyle.redText) { deletedCategory = category }
      }
   }

   private func addCategory() {
      let name = trimmed(newCategoryName)
      guard !name.isEmpty else { return }
      categoryManager.createCategory(name: name)
      newCategoryName = ""
   }

   private func trimmed(_ name: String) -> String {
      name.trimmingCharacters(in: .whitespacesAndNewlines)
   }

   private func move(_ index: Int, by step: Int) {
      // The destination counts the category itself
      withAnimation(LaunchpadConstants.easeInOutAnimation) {
         categoryManager.reorderCategories(from: IndexSet(integer: index), to: step > 0 ? index + 2 : index - 1)
      }
   }
   
   private func saveEdit() {
      guard let category = selectedCategory else { return }
      let name = trimmed(editedName)
      if !name.isEmpty { categoryManager.renameCategory(category: category, newName: name) }
      selectedCategory = nil
   }
}
