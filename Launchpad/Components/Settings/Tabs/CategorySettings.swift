import SwiftUI

struct CategorySettings: View {
   @ObservedObject private var categoryManager = CategoryManager.shared
   @ObservedObject private var appManager = AppManager.shared
   
   @State private var newCategoryName = ""
   @State private var deletedCategory: Category?
   @State private var selectedCategory: Category?
   @State private var editedName: String = ""
   
   var body: some View {
      VStack(alignment: .leading, spacing: 20) {
         VStack(alignment: .leading, spacing: 12) {
            Text(L10n.categories)
               .font(.headline)
               .foregroundColor(.primary)
            
            Text(L10n.categoriesDescription)
               .font(.subheadline)
               .foregroundColor(.secondary)
            
            Text(L10n.createCategory)
               .font(.headline)
               .foregroundColor(.primary)
            
            HStack(spacing: 8) {
               TextField(L10n.categoryName, text: $newCategoryName)
                  .textFieldStyle(.roundedBorder)
                  .onSubmit(addCategory)
               
               Button(action: addCategory) {
                  Image(systemName: "plus.circle.fill")
               }
               .buttonStyle(.borderedProminent)
               .disabled(trimmed(newCategoryName).isEmpty)
            }
         }
         
         VStack(alignment: .leading, spacing: 12) {
            Text(L10n.manageCategories)
               .font(.headline)
               .foregroundColor(.primary)
            
            if categoryManager.categories.isEmpty {
               Text(L10n.noCategories)
                  .font(.subheadline)
                  .foregroundColor(.secondary)
                  .italic()
                  .padding(.vertical, 8)
            } else {
               ScrollView {
                  VStack(spacing: 8) {
                     ForEach(Array(categoryManager.categories.enumerated()), id: \.element.id) { index, category in
                        HStack {
                           if let selected = selectedCategory, selected.id == category.id {
                              TextField(L10n.categoryName, text: $editedName)
                                 .textFieldStyle(RoundedBorderTextFieldStyle())
                                 .onSubmit {
                                    saveEdit()
                                 }
                              
                              Button(L10n.apply) {
                                 saveEdit()
                              }
                              .buttonStyle(.bordered)
                              
                              Button(L10n.cancel) {
                                 editedName = category.name
                                 selectedCategory = nil
                              }
                              .buttonStyle(.bordered)
                           } else {
                              Image(systemName: "tag.fill")
                                 .foregroundColor(.blue)
                              Text(category.name.isEmpty ? L10n.untitledCategory : category.name)
                                 .font(.body)
                              Text("(\(category.appPaths.count))")
                                 .font(.caption)
                                 .foregroundColor(.secondary)
                              Spacer()
                              Button { move(index, by: -1) } label: { Image(systemName: "chevron.up").frame(width: 20, height: 20).contentShape(Rectangle()) }
                                 .buttonStyle(.plain)
                                 .disabled(index == 0)
                                 .help(L10n.moveUp)
                                 .accessibilityLabel(L10n.moveUp)
                              Button { move(index, by: 1) } label: { Image(systemName: "chevron.down").frame(width: 20, height: 20).contentShape(Rectangle()) }
                                 .buttonStyle(.plain)
                                 .disabled(index == categoryManager.categories.count - 1)
                                 .help(L10n.moveDown)
                                 .accessibilityLabel(L10n.moveDown)
                              Button(action: {
                                 selectedCategory = category
                                 editedName = category.name
                              }) {
                                 Image(systemName: "pencil")
                              }
                              .buttonStyle(.plain)
                              
                              Button(action: { deletedCategory = category }) {
                                 Image(systemName: "trash")
                                    .foregroundColor(.red)
                              }
                              .buttonStyle(.plain)
                           }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                           RoundedRectangle(cornerRadius: 6)
                              .fill(Color.primary.opacity(0.05))
                        )
                     }
                  }
               }
            }
         }
      }
      .padding(.horizontal, 8)
      .alert(L10n.deleteCategoryTitle, isPresented: Binding(get: { deletedCategory != nil }, set: { if !$0 { deletedCategory = nil } }), presenting: deletedCategory) { category in
         Button(L10n.cancel, role: .cancel) {}
         Button(L10n.deleteCategory, role: .destructive) { categoryManager.deleteCategory(category: category) }
      } message: { _ in
         Text(L10n.deleteCategoryMessage)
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
