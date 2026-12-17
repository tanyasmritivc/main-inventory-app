import UIKit

/// UIKit owns presentation and editing. The caller resolves the selected row and imports the file.
final class SpreadsheetDestinationController: UITableViewController, UITextFieldDelegate {
  private let light: Bool
  private let ink = UIColor(red: 10/255, green: 10/255, blue: 11/255, alpha: 1)
  private let filename: String
  private let maxLength: Int
  private let retry: () -> Void
  private let completion: ([String: Any]?) -> Void
  private let name = UITextField()
  private let validation = UILabel()
  private var spaces: [[String: String]] = []
  private var canCreate = false
  private var selected: Int?
  private var creating = false
  private var loading = true
  private var loadFailed = false
  private var finishing = false

  init(model: [String: Any], retry: @escaping () -> Void, completion: @escaping ([String: Any]?) -> Void) {
    light = model["dark"] as? Bool == false
    filename = model["filename"] as? String ?? "Spreadsheet"
    maxLength = model["maxLength"] as? Int ?? 100
    self.retry = retry
    self.completion = completion
    super.init(style: .insetGrouped)
    name.text = model["suggestion"] as? String
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

  override func viewDidLoad() {
    super.viewDidLoad()
    title = "Save to a space"
    navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancel))
    navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", style: .done, target: self, action: #selector(save))
    for item in [navigationItem.leftBarButtonItem, navigationItem.rightBarButtonItem] {
      item?.setTitleTextAttributes([.font: UIFont.findezFont(forTextStyle: .body)], for: .normal)
    }
    navigationController?.navigationBar.titleTextAttributes = [.font: UIFont.findezFont(forTextStyle: .headline)]
    if light {
      let backdrop = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterialLight))
      backdrop.contentView.backgroundColor = UIColor.white.withAlphaComponent(0.92)
      tableView.backgroundColor = .clear
      tableView.backgroundView = backdrop
      tableView.tintColor = ink
      name.textColor = ink
      navigationController?.navigationBar.tintColor = ink
      navigationController?.navigationBar.titleTextAttributes?[.foregroundColor] = ink
      if #available(iOS 26.0, *) {
        navigationItem.rightBarButtonItem?.style = .prominent
        navigationItem.rightBarButtonItem?.tintColor = ink
      }
    }
    tableView.keyboardDismissMode = .interactive
    tableView.rowHeight = UITableView.automaticDimension
    tableView.estimatedRowHeight = 48
    name.placeholder = "Space name"
    name.accessibilityLabel = "Space name"
    name.clearButtonMode = .whileEditing
    name.font = .findezFont(forTextStyle: .body)
    name.adjustsFontForContentSizeCategory = true
    name.returnKeyType = .done
    name.delegate = self
    name.addTarget(self, action: #selector(nameChanged), for: .editingChanged)
    validation.font = .findezFont(forTextStyle: .footnote)
    validation.adjustsFontForContentSizeCategory = true
    validation.textColor = .systemRed
    validation.numberOfLines = 0
    refreshValidation()
  }

  func update(_ data: [String: Any]) {
    loading = false
    loadFailed = data["loadFailed"] as? Bool == true
    spaces = data["spaces"] as? [[String: String]] ?? []
    canCreate = data["canCreate"] as? Bool == true
    creating = canCreate && spaces.isEmpty
    selected = nil
    tableView.reloadData()
    refreshValidation()
  }

  private var trimmedName: String { (name.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }

  private func refreshValidation() {
    var error: String?
    if creating {
      if trimmedName.unicodeScalars.count > maxLength {
        error = "Use \(maxLength) characters or fewer."
      } else if !trimmedName.isEmpty {
        let key = trimmedName.lowercased()
        if spaces.lazy.filter({ $0["name"]?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == key }).prefix(2).count == 2 {
          error = "Select the existing space you want to use."
        }
      }
    }
    validation.text = error
    validation.isHidden = error == nil
    navigationItem.rightBarButtonItem?.isEnabled = !loading && !finishing &&
      (creating ? !trimmedName.isEmpty && error == nil : selected != nil)
  }

  @objc private func nameChanged() {
    let previous = validation.text
    refreshValidation()
    if validation.text != previous {
      tableView.performBatchUpdates(nil)
      if let error = validation.text { UIAccessibility.post(notification: .announcement, argument: error) }
    }
  }

  func textFieldShouldReturn(_ textField: UITextField) -> Bool {
    textField.resignFirstResponder()
    return true
  }

  @objc private func cancel() { finish(nil) }

  @objc private func save() {
    guard navigationItem.rightBarButtonItem?.isEnabled == true else { return }
    if creating { finish(["name": trimmedName]) }
    else if let index = selected { finish(["index": index]) }
  }

  private func finish(_ result: [String: Any]?) {
    guard !finishing else { return }
    finishing = true
    completion(result)
  }

  override func numberOfSections(in tableView: UITableView) -> Int { creating && !spaces.isEmpty ? 3 : 2 }

  override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
    if section == 0 { return "File" }
    return isNameSection(section) ? "New space name" : "Destination"
  }

  override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
    section == 0 ? "Sheet quantities replace the counts of matching items in this space. Blank counts keep the current quantity." : nil
  }

  override func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
    (view as? UITableViewHeaderFooterView)?.textLabel?.font = .findezFont(forTextStyle: .footnote)
  }

  override func tableView(_ tableView: UITableView, willDisplayFooterView view: UIView, forSection section: Int) {
    (view as? UITableViewHeaderFooterView)?.textLabel?.font = .findezFont(forTextStyle: .footnote)
  }

  private func isNameSection(_ section: Int) -> Bool {
    creating && section == (spaces.isEmpty ? 1 : 2)
  }

  override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    if section == 0 || isNameSection(section) { return 1 }
    return max(1, spaces.count + (canCreate ? 1 : 0))
  }

  override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
    var content = cell.defaultContentConfiguration()
    content.textProperties.font = .findezFont(forTextStyle: .body, weight: .medium)
    content.secondaryTextProperties.font = .findezFont(forTextStyle: .subheadline)
    if light {
      cell.backgroundColor = UIColor.black.withAlphaComponent(0.045)
      content.textProperties.color = ink
      content.imageProperties.tintColor = ink
    }
    cell.selectionStyle = .none
    if indexPath.section == 0 {
      content.text = filename
      content.textProperties.numberOfLines = 2
      content.textProperties.lineBreakMode = .byTruncatingMiddle
      content.image = UIImage(systemName: "doc")
    } else if isNameSection(indexPath.section) {
      let stack = UIStackView(arrangedSubviews: [name, validation])
      stack.axis = .vertical
      stack.spacing = 6
      stack.translatesAutoresizingMaskIntoConstraints = false
      cell.contentView.addSubview(stack)
      let margins = cell.contentView.layoutMarginsGuide
      NSLayoutConstraint.activate([
        stack.leadingAnchor.constraint(equalTo: margins.leadingAnchor), stack.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
        stack.topAnchor.constraint(equalTo: margins.topAnchor), stack.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
        cell.contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
      ])
      return cell
    } else if loading {
      content.text = "Loading spaces…"
      let spinner = UIActivityIndicatorView(style: .medium)
      spinner.startAnimating()
      cell.accessoryView = spinner
    } else if loadFailed {
      content.text = "Retry loading spaces"
      cell.selectionStyle = .default
      cell.accessibilityTraits.insert(.button)
    } else if spaces.isEmpty {
      content.text = "You need edit access to a space to import this file."
    } else {
      let isNew = indexPath.row == spaces.count
      content.text = isNew ? "New space" : spaces[indexPath.row]["name"]
      content.secondaryText = isNew ? nil : spaces[indexPath.row]["detail"]
      if isNew { content.image = UIImage(systemName: "plus") }
      if isNew ? creating : selected == indexPath.row {
        cell.accessoryType = .checkmark
        cell.accessibilityTraits.insert(.selected)
      }
      cell.selectionStyle = .default
      cell.accessibilityTraits.insert(.button)
    }
    cell.contentConfiguration = content
    return cell
  }

  override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: true)
    guard indexPath.section == 1, !isNameSection(1), !loading else { return }
    if loadFailed {
      loading = true
      tableView.reloadData()
      retry()
      return
    }
    guard !spaces.isEmpty else { return }
    creating = indexPath.row == spaces.count && canCreate
    selected = creating ? nil : indexPath.row
    view.endEditing(true)
    tableView.reloadData()
    refreshValidation()
    if creating {
      tableView.scrollToRow(at: IndexPath(row: 0, section: 2), at: .middle, animated: !UIAccessibility.isReduceMotionEnabled)
    }
  }
}
