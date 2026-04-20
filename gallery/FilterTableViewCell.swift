//
//  FilterTableViewCell.swift
//  gallery
//
//  Created by Laura Antelo Gonzalez on 16/4/26.
//

import UIKit

class FilterTableViewCell: UITableViewCell {

    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var slider: UISlider!
    @IBOutlet weak var valueLabel: UILabel!
    
    var decimals: Int = 2
    var onValueChanged: ((Float) -> Void)?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        onValueChanged = nil
    }
    
    func configure(title: String, minValue: Float, maxValue: Float, currentValue: Float, decimals: Int) {
        
        titleLabel.text = title
        slider.minimumValue = minValue
        slider.maximumValue = maxValue
        slider.value = currentValue
        self.decimals = decimals
        valueLabel.text = format(currentValue)
    }
    
    
    @IBAction func sliderValueChanged(_ sender: UISlider) {
        valueLabel.text = format(sender.value)
        onValueChanged?(sender.value)
    }
    
    private func format(_ value: Float) -> String {
        return String(format: "%.\(decimals)f", value)
    }

}
