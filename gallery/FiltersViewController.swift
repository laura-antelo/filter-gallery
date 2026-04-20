//
//  FiltersViewController.swift
//  gallery
//
//  Created by Laura Antelo Gonzalez on 15/4/26.
//

import UIKit
import CoreImage

enum Filter: String, Codable {
    case monochrome
    case bloom
    case pixellate
    case sepia
    case exposure
}
struct AppliedFilter: Codable {
    var filter: Filter
    var parameters: [String: Float]
}
struct FilterParameterItem {
    let key: String
    let title: String
    let minValue: Float
    let maxValue: Float
    let defaultValue: Float
    let decimals: Int
}

struct FilterSectionItem {
    let filter: Filter
    let title: String
    let rows: [FilterParameterItem]
}

class FiltersViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {
    
    @IBOutlet weak var imageView: UIImageView!
    @IBOutlet weak var tableView: UITableView!
    
    var originalImage: UIImage!
    var initialFilters: [AppliedFilter] = []
    var onFilterSaved: (([AppliedFilter], UIImage) -> Void)?
    
    private let context = CIContext()
    private let renderQueue = DispatchQueue(label: "filters.render.queue", qos: .userInitiated)
    
    private var renderVersion = 0
    private var sections: [FilterSectionItem] = []
    private var currentValues: [String: Float] = [:]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        imageView.image = originalImage
        
        buildSections()
        loadDefaultValues()
        loadInitialFilters()
        
        tableView.reloadData()
        renderPreview()
    }
    
    @IBAction func discardTapped(_ sender: UIButton) {
        onFilterSaved?([], originalImage)
        navigationController?.popViewController(animated: true)
    }
    
    @IBAction func savedTapped(_ sender: UIButton) {
        let filters = buildAppliedFilters()
        let baseImage = originalImage!
        
        renderQueue.async {
            let finalImage = self.applyFilters(to: baseImage, filters: filters) ?? baseImage
            
            DispatchQueue.main.async {
                self.onFilterSaved?(filters, finalImage)
                self.navigationController?.popViewController(animated: true)
            }
        }
    }
    
    private func buildAppliedFilters() -> [AppliedFilter] {
        var appliedFilters: [AppliedFilter] = []
        
        let monoRed = currentValues["monochrome.red"] ?? 0.75
        let monoBlue = currentValues["monochrome.blue"] ?? 0.75
        let monoGreen = currentValues["monochrome.green"] ?? 0.75
        let monoIntensity = currentValues["monochrome.intensity"] ?? 0.0
        
        if monoIntensity > 0 {
            appliedFilters.append(AppliedFilter(filter: .monochrome, parameters: [ "red": monoRed, "green": monoGreen, "blue": monoBlue, "intensity": monoIntensity ]))
        }
        
        let bloomIntensity = currentValues["bloom.intensity"] ?? 0
        let bloomRadius = currentValues["bloom.radius"] ?? 10
        
        if bloomIntensity > 0 {
            appliedFilters.append(AppliedFilter(filter: .bloom, parameters: [ "intensity": bloomIntensity, "radius": bloomRadius ]))
        }
        
        let pixelScale = currentValues["pixellate.scale"] ?? 0
        
        if pixelScale > 0 {
            appliedFilters.append(AppliedFilter(filter: .pixellate, parameters: [ "scale": pixelScale ]))
        }
        
        let sepiaIntensity = currentValues["sepia.intensity"] ?? 0
        
        if sepiaIntensity > 0 {
            appliedFilters.append(AppliedFilter(filter: .sepia, parameters: [ "intensity": sepiaIntensity ]))
        }
        
        let exposureEV = currentValues["exposure.ev"] ?? 0
        
        if abs(exposureEV) > 0 {
            appliedFilters.append(AppliedFilter(filter: .exposure, parameters: [ "ev": exposureEV ]))
        }
        
        return appliedFilters
    }
    
    private func renderPreview() {
        let filters = buildAppliedFilters()
        let baseImage = originalImage!
        
        renderVersion += 1
        let currentRenderVersion = renderVersion
        
        renderQueue.async {
            let renderedImage = self.applyFilters(to: baseImage, filters: filters) ?? baseImage
            
            DispatchQueue.main.async {
                guard currentRenderVersion == self.renderVersion else { return }
                self.imageView.image = renderedImage
            }
        }
    }
    
    private func applyFilters(to image: UIImage, filters: [AppliedFilter]) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        
        let inputImage = CIImage(cgImage: cgImage)
        var currentImage = inputImage
        
        for filterData in filters {
            switch filterData.filter {
            case .monochrome:
                guard let filter = CIFilter(name: "CIColorMonochrome") else { continue }
                filter.setValue(currentImage, forKey: kCIInputImageKey)
                
                let red = filterData.parameters["red"] ?? 0.75
                let green = filterData.parameters["green"] ?? 0.75
                let blue = filterData.parameters["blue"] ?? 0.75
                
                filter.setValue(CIColor(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue)), forKey: "inputColor")
                filter.setValue(filterData.parameters["intensity"] ?? 0, forKey: kCIInputIntensityKey)
                currentImage = filter.outputImage ?? currentImage
            case .bloom:
                guard let filter = CIFilter(name: "CIBloom") else { continue }
                filter.setValue(currentImage, forKey: kCIInputImageKey)
                filter.setValue(filterData.parameters["radius"] ?? 10.0, forKey: kCIInputRadiusKey)
                filter.setValue(filterData.parameters["intensity"] ?? 0, forKey: kCIInputIntensityKey)
                currentImage = filter.outputImage ?? currentImage
            case .pixellate:
                guard let filter = CIFilter(name: "CIPixellate") else { continue }
                filter.setValue(currentImage, forKey: kCIInputImageKey)
                filter.setValue(filterData.parameters["scale"] ?? 0, forKey: kCIInputScaleKey)
                currentImage = filter.outputImage ?? currentImage
            case .sepia:
                guard let filter = CIFilter(name: "CISepiaTone") else { continue }
                filter.setValue(currentImage, forKey: kCIInputImageKey)
                filter.setValue(filterData.parameters["intensity"] ?? 0, forKey: kCIInputIntensityKey)
                currentImage = filter.outputImage ?? currentImage
            case .exposure:
                guard let filter = CIFilter(name: "CIExposureAdjust") else { continue }
                filter.setValue(currentImage, forKey: kCIInputImageKey)
                filter.setValue(filterData.parameters["ev"] ?? 0, forKey: kCIInputEVKey)
                currentImage = filter.outputImage ?? currentImage
            }
        }
        
        let finalImage = currentImage.cropped(to: inputImage.extent)
        
        guard let outputCGImage = context.createCGImage(finalImage, from: finalImage.extent) else {
            return nil
        }
        
        return UIImage(cgImage: outputCGImage)
    }

    // MARK: - Inicialización
    
    private func buildSections() {
        sections = [
            FilterSectionItem(filter: .monochrome, title: "Monochromatic", rows: [
                FilterParameterItem(key: "red", title: "Rojo", minValue: 0, maxValue: 1, defaultValue: 0.75, decimals: 2),
                FilterParameterItem(key: "green", title: "Verde", minValue: 0, maxValue: 1, defaultValue: 0.75, decimals: 2),
                FilterParameterItem(key: "blue", title: "Azul", minValue: 0, maxValue: 1, defaultValue: 0.75, decimals: 2),
                FilterParameterItem(key: "intensity", title: "Intensidad", minValue: 0, maxValue: 1, defaultValue: 0, decimals: 2)
            ]),
            FilterSectionItem(filter: .bloom, title: "Bloom", rows: [
                FilterParameterItem(key: "radius", title: "Radio", minValue: 0, maxValue: 30, defaultValue: 10, decimals: 1),
                FilterParameterItem(key: "intensity", title: "Intensidad", minValue: 0, maxValue: 1, defaultValue: 0, decimals: 2)
            ]),
            FilterSectionItem(filter: .pixellate, title: "Pixellate", rows: [
                FilterParameterItem(key: "scale", title: "Escala", minValue: 0, maxValue: 40, defaultValue: 0, decimals: 0)
            ]),
            FilterSectionItem(filter: .sepia, title: "Sepia", rows: [
                FilterParameterItem(key: "intensity", title: "Intensidad", minValue: 0, maxValue: 1, defaultValue: 0, decimals: 2)
            ]),
            FilterSectionItem(filter: .exposure, title: "Exposure", rows: [
                FilterParameterItem(key: "ev", title: "EV", minValue: -2, maxValue: 2, defaultValue: 0, decimals: 1)
            ]),
        ]
    }
    
    private func loadDefaultValues() {
        currentValues.removeAll()
        
        for section in sections {
            for row in section.rows {
                let identifier = parameterIdentifier(filter: section.filter, parameterKey: row.key)
                currentValues[identifier] = row.defaultValue
            }
        }
    }
    
    private func loadInitialFilters() {
        guard !initialFilters.isEmpty else { return }
        
        for appliedFilter in initialFilters {
            for (key, value) in appliedFilter.parameters {
                let identifier = parameterIdentifier(filter: appliedFilter.filter, parameterKey:key)
                currentValues[identifier] = value
            }
        }
    }
    
    private func parameterIdentifier(filter: Filter, parameterKey: String) -> String {
        return "\(filter.rawValue).\(parameterKey)"
    }
    
    // MARK: - Table View
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return sections.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return sections[section].rows.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let sectionItem = sections[indexPath.section]
        let rowItem = sectionItem.rows[indexPath.row]
        let identifier = parameterIdentifier(filter: sectionItem.filter, parameterKey: rowItem.key)
        let currentValue = currentValues[identifier] ?? rowItem.defaultValue
        
        let cell = tableView.dequeueReusableCell(withIdentifier: "FilterParameterCell", for: indexPath) as! FilterTableViewCell
        
        cell.configure(title: rowItem.title, minValue: rowItem.minValue, maxValue: rowItem.maxValue, currentValue: currentValue, decimals: rowItem.decimals)
        
        cell.onValueChanged = { [weak self] newValue in
            guard let self = self else { return }
            self.currentValues[identifier] = newValue
            self.renderPreview()
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return sections[section].title
    }

}
