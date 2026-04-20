//
//  DetailsCollectionViewCell.swift
//  gallery
//
//  Created by Laura Antelo Gonzalez on 16/4/26.
//

import UIKit

class DetailsCollectionViewCell: UICollectionViewCell {
    @IBOutlet weak var titleLabel: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        
        titleLabel.text = nil
    }
    
    func configure(with filter: AppliedFilter) {
        titleLabel.text = filterTitle(for: filter.filter)
    }
    
    private func filterTitle(for filter: Filter) -> String {
        switch filter {
        case .monochrome: return "Monochrome"
        case .bloom: return "Bloom"
        case .pixellate: return "Pixellate"
        case .sepia: return "Sepia"
        case .exposure: return "Exposure"
        }
    }
}
