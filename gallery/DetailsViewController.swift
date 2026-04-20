//
//  DetailsViewController.swift
//  gallery
//
//  Created by Laura Antelo Gonzalez on 16/4/26.
//

import UIKit

class DetailsViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate {
    
    @IBOutlet weak var imageView: UIImageView!
    @IBOutlet weak var collectionView: UICollectionView!
    
    var currentImage: UIImage!
    var remoteURL: String?
    var appliedFilters: [AppliedFilter] = []
    
    var onPhotoDeleted: (() -> Void)?
    var onPhotoUpdated: ((UIImage, [AppliedFilter]) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        
        imageView.image = currentImage
        collectionView.reloadData()
    }
    
    @IBAction func deletePhotoTapped(_ sender: Any) {
        let alert = UIAlertController(title: "Borrar foto", message: "¿Seguro que quieres borrar esa imagen?", preferredStyle: .alert)
        
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Borrar", style: .destructive) { _ in
            self.onPhotoDeleted?()
            self.navigationController?.popViewController(animated: true)
        })
        
        present(alert, animated: true)
    }
    
    // MARK: - Exportar
    
    @IBAction func shareTapped(_ sender: UIButton) {
        guard let image = currentImage else { return }
        
        let activityVC = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        
        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = sender
            popover.sourceRect = sender.bounds
        }
        
        present(activityVC, animated: true)
    }
    
    // MARK: - Collection View
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return appliedFilters.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "DetailsCell", for: indexPath) as! DetailsCollectionViewCell
        let filter = appliedFilters[indexPath.item]
        cell.configure(with: filter)
        return cell
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showFilters" {
            guard let destination = segue.destination as? FiltersViewController else { return }
            
            destination.originalImage = currentImage
            destination.initialFilters = appliedFilters
            
            destination.onFilterSaved = { [weak self] newFilters, newImage in
                guard let self = self else { return }
                
                self.currentImage = newImage
                self.appliedFilters = newFilters
                
                self.imageView.image = newImage
                self.collectionView.reloadData()
                
                self.onPhotoUpdated?(newImage, newFilters)
            }
        }
    }
}
