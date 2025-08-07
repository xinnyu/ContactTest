//
//  ViewController.swift
//  ContactTest
//
//  Created by PAN XINYU on 8/7/25.
//

import UIKit
import Contacts
import PhoneNumberKit

struct ContactInfo {
    let name: String
    let originalPhoneNumber: String
    let formattedPhoneNumber: String
    let isFormatSuccessful: Bool
    let isMobile: Bool
    let phoneNumberType: String
    let countryCode: UInt64?
    let regionID: String?
}

class ViewController: UIViewController {
    
    private let searchBar = UISearchBar()
    private let tableView = UITableView()
    private var allContacts: [ContactInfo] = []
    private var displayedContacts: [ContactInfo] = []
    private var showOnlyMobile = false
    private let filterButton = UIButton(type: .system)
    private let typeFilterButton = UIButton(type: .system)
    private let regionFilterButton = UIButton(type: .system)
    private let loadingIndicator = UIActivityIndicatorView(style: .large)
    private let loadingLabel = UILabel()
    
    // 筛选状态
    private var searchText = ""
    private var selectedPhoneType: String?
    private var selectedRegion: String?
    private var availableTypes: Set<String> = []
    private var availableRegions: Set<String> = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        requestContactsPermission()
    }
    
    private func setupUI() {
        title = "联系人列表"
        view.backgroundColor = .systemBackground
        
        // 搜索框
        searchBar.placeholder = "搜索联系人或电话号码"
        searchBar.delegate = self
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        
        // 按钮设置
        filterButton.setTitle("仅手机号", for: .normal)
        filterButton.addTarget(self, action: #selector(toggleMobileFilter), for: .touchUpInside)
        filterButton.translatesAutoresizingMaskIntoConstraints = false
        
        typeFilterButton.setTitle("所有类型", for: .normal)
        typeFilterButton.addTarget(self, action: #selector(showTypeFilter), for: .touchUpInside)
        typeFilterButton.translatesAutoresizingMaskIntoConstraints = false
        
        regionFilterButton.setTitle("所有地区", for: .normal)
        regionFilterButton.addTarget(self, action: #selector(showRegionFilter), for: .touchUpInside)
        regionFilterButton.translatesAutoresizingMaskIntoConstraints = false
        
        // TableView
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(ContactTableViewCell.self, forCellReuseIdentifier: "ContactCell")
        
        // Loading
        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        loadingIndicator.hidesWhenStopped = true
        loadingLabel.text = "正在加载联系人..."
        loadingLabel.textAlignment = .center
        loadingLabel.translatesAutoresizingMaskIntoConstraints = false
        
        // 按钮容器
        let buttonStack = UIStackView(arrangedSubviews: [filterButton, typeFilterButton, regionFilterButton])
        buttonStack.axis = .horizontal
        buttonStack.distribution = .fillEqually
        buttonStack.spacing = 8
        buttonStack.translatesAutoresizingMaskIntoConstraints = false
        
        view.addSubview(searchBar)
        view.addSubview(buttonStack)
        view.addSubview(tableView)
        view.addSubview(loadingIndicator)
        view.addSubview(loadingLabel)
        
        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            searchBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            searchBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            
            buttonStack.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 8),
            buttonStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            buttonStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            buttonStack.heightAnchor.constraint(equalToConstant: 36),
            
            tableView.topAnchor.constraint(equalTo: buttonStack.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            loadingIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -20),
            
            loadingLabel.topAnchor.constraint(equalTo: loadingIndicator.bottomAnchor, constant: 16),
            loadingLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }
    
    @objc private func toggleMobileFilter() {
        showOnlyMobile.toggle()
        filterButton.setTitle(showOnlyMobile ? "仅手机号 ✓" : "仅手机号", for: .normal)
        updateDisplayedContacts()
    }
    
    @objc private func showTypeFilter() {
        let alert = UIAlertController(title: "选择电话类型", message: nil, preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: "所有类型", style: .default) { _ in
            self.selectedPhoneType = nil
            self.typeFilterButton.setTitle("所有类型", for: .normal)
            self.updateDisplayedContacts()
        })
        
        for type in availableTypes.sorted() {
            let action = UIAlertAction(title: type, style: .default) { _ in
                self.selectedPhoneType = type
                self.typeFilterButton.setTitle(type, for: .normal)
                self.updateDisplayedContacts()
            }
            if selectedPhoneType == type {
                action.setValue(true, forKey: "checked")
            }
            alert.addAction(action)
        }
        
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        
        if let popover = alert.popoverPresentationController {
            popover.sourceView = typeFilterButton
            popover.sourceRect = typeFilterButton.bounds
        }
        
        present(alert, animated: true)
    }
    
    @objc private func showRegionFilter() {
        let alert = UIAlertController(title: "选择地区", message: nil, preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: "所有地区", style: .default) { _ in
            self.selectedRegion = nil
            self.regionFilterButton.setTitle("所有地区", for: .normal)
            self.updateDisplayedContacts()
        })
        
        for region in availableRegions.sorted() {
            let action = UIAlertAction(title: region, style: .default) { _ in
                self.selectedRegion = region
                self.regionFilterButton.setTitle(region, for: .normal)
                self.updateDisplayedContacts()
            }
            if selectedRegion == region {
                action.setValue(true, forKey: "checked")
            }
            alert.addAction(action)
        }
        
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        
        if let popover = alert.popoverPresentationController {
            popover.sourceView = regionFilterButton
            popover.sourceRect = regionFilterButton.bounds
        }
        
        present(alert, animated: true)
    }
    
    private func updateDisplayedContacts() {
        var filtered = allContacts
        
        // 应用搜索筛选
        if !searchText.isEmpty {
            filtered = filtered.filter { contact in
                contact.name.lowercased().contains(searchText.lowercased()) ||
                contact.originalPhoneNumber.contains(searchText) ||
                contact.formattedPhoneNumber.contains(searchText)
            }
        }
        
        // 应用手机号筛选
        if showOnlyMobile {
            filtered = filtered.filter { $0.isMobile }
        }
        
        // 应用类型筛选
        if let selectedType = selectedPhoneType {
            filtered = filtered.filter { $0.phoneNumberType == selectedType }
        }
        
        // 应用地区筛选
        if let selectedRegion = selectedRegion {
            filtered = filtered.filter { $0.regionID == selectedRegion }
        }
        
        displayedContacts = filtered
        tableView.reloadData()
    }
    
    private func requestContactsPermission() {
        let store = CNContactStore()
        
        switch CNContactStore.authorizationStatus(for: .contacts) {
        case .authorized:
            loadContacts()
        case .notDetermined:
            store.requestAccess(for: .contacts) { granted, error in
                DispatchQueue.main.async {
                    if granted {
                        self.loadContacts()
                    } else {
                        self.showPermissionAlert()
                    }
                }
            }
        case .denied, .restricted:
            showPermissionAlert()
        @unknown default:
            break
        }
    }
    
    private func loadContacts() {
        // 显示loading
        DispatchQueue.main.async {
            self.loadingIndicator.startAnimating()
            self.loadingLabel.isHidden = false
            self.tableView.isHidden = true
        }
        
        DispatchQueue.global(qos: .userInitiated).async {
            let store = CNContactStore()
            let keys = [CNContactGivenNameKey, CNContactFamilyNameKey, CNContactPhoneNumbersKey, CNContactNicknameKey, CNContactOrganizationNameKey] as [CNKeyDescriptor]
            let request = CNContactFetchRequest(keysToFetch: keys)
            
            var contactInfos: [ContactInfo] = []
            var types: Set<String> = []
            var regions: Set<String> = []
            
            do {
                try store.enumerateContacts(with: request) { contact, _ in
                    var name = ""
                    
                    // 优先使用组合名称
                    if !contact.givenName.isEmpty || !contact.familyName.isEmpty {
                        name = "\(contact.familyName)\(contact.givenName)".trimmingCharacters(in: .whitespaces)
                    }
                    
                    // 如果组合名称为空，尝试使用其他字段
                    if name.isEmpty {
                        if !contact.nickname.isEmpty {
                            name = contact.nickname
                        } else if !contact.organizationName.isEmpty {
                            name = contact.organizationName
                        }
                    }
                    
                    // 最终回退
                    if name.isEmpty {
                        name = "未知联系人"
                    }
                    
                    // 调试信息
                    if name == "未知联系人" {
                        print("Debug - 未知联系人: familyName='\(contact.familyName)', givenName='\(contact.givenName)', nickname='\(contact.nickname)', organization='\(contact.organizationName)'")
                    }
                    
                    for phoneNumber in contact.phoneNumbers {
                        let originalNumber = phoneNumber.value.stringValue
                        let result = self.processPhoneNumber(originalNumber)
                        
                        let contactInfo = ContactInfo(
                            name: name,
                            originalPhoneNumber: originalNumber,
                            formattedPhoneNumber: result.formatted,
                            isFormatSuccessful: result.isSuccessful,
                            isMobile: result.isMobile,
                            phoneNumberType: result.type,
                            countryCode: result.countryCode,
                            regionID: result.regionID
                        )
                        contactInfos.append(contactInfo)
                        
                        // 收集可用的类型和地区
                        if result.isSuccessful {
                            types.insert(result.type)
                            if let region = result.regionID {
                                regions.insert(region)
                            }
                        }
                    }
                }
            } catch {
                print("Failed to fetch contacts: \(error)")
            }
            
            DispatchQueue.main.async {
                self.allContacts = contactInfos
                self.availableTypes = types
                self.availableRegions = regions
                self.loadingIndicator.stopAnimating()
                self.loadingLabel.isHidden = true
                self.tableView.isHidden = false
                self.updateDisplayedContacts()
            }
        }
    }
    
    private func processPhoneNumber(_ phoneNumber: String) -> (formatted: String, isSuccessful: Bool, isMobile: Bool, type: String, countryCode: UInt64?, regionID: String?) {
        do {
            let phoneNumberKit = PhoneNumberUtility()
            let parsedNumber = try phoneNumberKit.parse(phoneNumber)
            
            // 格式化为E164格式（无空格）
            let formattedNumber = phoneNumberKit.format(parsedNumber, toType: .e164)
            let isMobile = parsedNumber.type == .mobile || parsedNumber.type == .fixedOrMobile
            let typeString = String(describing: parsedNumber.type)
            let countryCode = parsedNumber.countryCode
            let regionID = phoneNumberKit.getRegionCode(of: parsedNumber)
            
            return (formattedNumber, true, isMobile, typeString, countryCode, regionID)
        } catch {
            return ("识别失败", false, false, "解析失败", nil, nil)
        }
    }
    
    private func showPermissionAlert() {
        let alert = UIAlertController(
            title: "需要通讯录权限",
            message: "请在设置中允许访问通讯录",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "确定", style: .default))
        present(alert, animated: true)
    }
}

extension ViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return displayedContacts.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ContactCell", for: indexPath) as! ContactTableViewCell
        let contact = displayedContacts[indexPath.row]
        cell.configure(with: contact)
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 120
    }
}

class ContactTableViewCell: UITableViewCell {
    private let nameLabel = UILabel()
    private let originalNumberLabel = UILabel()
    private let formattedNumberLabel = UILabel()
    private let typeLabel = UILabel()
    private let countryInfoLabel = UILabel()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        nameLabel.font = UIFont.boldSystemFont(ofSize: 16)
        originalNumberLabel.font = UIFont.systemFont(ofSize: 14)
        originalNumberLabel.textColor = .systemBlue
        formattedNumberLabel.font = UIFont.systemFont(ofSize: 14)
        formattedNumberLabel.textColor = .systemGray
        typeLabel.font = UIFont.systemFont(ofSize: 12)
        typeLabel.textColor = .systemOrange
        countryInfoLabel.font = UIFont.systemFont(ofSize: 12)
        countryInfoLabel.textColor = .systemPurple
        
        [nameLabel, originalNumberLabel, formattedNumberLabel, typeLabel, countryInfoLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }
        
        NSLayoutConstraint.activate([
            nameLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            originalNumberLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),
            originalNumberLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            originalNumberLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            formattedNumberLabel.topAnchor.constraint(equalTo: originalNumberLabel.bottomAnchor, constant: 4),
            formattedNumberLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            formattedNumberLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            typeLabel.topAnchor.constraint(equalTo: formattedNumberLabel.bottomAnchor, constant: 4),
            typeLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            typeLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            countryInfoLabel.topAnchor.constraint(equalTo: typeLabel.bottomAnchor, constant: 4),
            countryInfoLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            countryInfoLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            countryInfoLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8)
        ])
    }
    
    func configure(with contact: ContactInfo) {
        nameLabel.text = contact.name
        originalNumberLabel.text = "原号码: \(contact.originalPhoneNumber)"
        
        if contact.isFormatSuccessful {
            formattedNumberLabel.text = "格式化: \(contact.formattedPhoneNumber)"
            formattedNumberLabel.textColor = .systemGreen
        } else {
            formattedNumberLabel.text = "格式化: \(contact.formattedPhoneNumber)"
            formattedNumberLabel.textColor = .systemRed
        }
        
        typeLabel.text = "类型: \(contact.phoneNumberType)"
        
        // 显示国家码和regionID
        var countryInfo = ""
        if let countryCode = contact.countryCode {
            countryInfo += "国家码: +\(countryCode)"
        }
        if let regionID = contact.regionID {
            if !countryInfo.isEmpty {
                countryInfo += " | "
            }
            countryInfo += "地区: \(regionID)"
        }
        if countryInfo.isEmpty {
            countryInfo = "国家信息: 未知"
        }
        countryInfoLabel.text = countryInfo
    }
}

extension ViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        self.searchText = searchText
        updateDisplayedContacts()
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchText = ""
        searchBar.resignFirstResponder()
        updateDisplayedContacts()
    }
}

