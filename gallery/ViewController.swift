//
//  ViewController.swift
//  gallery
//
//  Created by Laura Antelo Gonzalez on 13/4/26.
//

import UIKit

struct PersistedPhoto: Codable {
    var id: String
    var remoteURL: String
    var filters: [AppliedFilter]
}

class ViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate {
    
    @IBOutlet weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet weak var collectionView: UICollectionView!
    
    private var imageInputHelper: ImageInputHelper!
    
    var photos: [PersistedPhoto] = []
    var images: [String: UIImage] = [:]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        imageInputHelper = ImageInputHelper(viewController: self)
        
        imageInputHelper.onImagePicked = { [weak self] image, remoteURL in
            guard let self = self else {return}
            
            let id = UUID().uuidString
            let photo = PersistedPhoto(id: id, remoteURL: remoteURL ?? "", filters: [])
            
            self.photos.append(photo)
            self.images[id] = image
            self.saveLibrary()
            self.collectionView.insertItems(at: [IndexPath(item: self.photos.count - 1, section: 0)])
        }
        
        loadLibrary()
        collectionView.reloadData()
    }
    
    @IBAction func addPhoto(_ sender: UIButton) {
        imageInputHelper.showOptions(from: sender)
    }
    
    // MARK: - Collection
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return photos.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "PhotoCell", for: indexPath) as! PhotoCollectionViewCell
        
        let photo = photos[indexPath.item]
        
        if let image = images[photo.id] {
            cell.imageView.image = image
        } else {
            cell.imageView.image = nil
            
            if !photo.remoteURL.isEmpty {
                Task {
                    let image = await self.imageInputHelper.descargarImagen(urlString: photo.remoteURL)
                    
                    await MainActor.run {
                        guard indexPath.item < self.photos.count,
                              self.photos[indexPath.item].id == photo.id else {return}
                        
                        if let image = image {
                            self.images[photo.id] = image
                            
                            if let visibleCell = collectionView.cellForItem(at: indexPath) as? PhotoCollectionViewCell {
                                visibleCell.imageView.image = image
                            }
                        }
                    }
                }
            }
        }
        
        return cell
    }
    
    // MARK: - Navigation
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showDetails" {
            guard let destination = segue.destination as? DetailsViewController else { return }
            
            var selectedIndexPath: IndexPath?
            
            if let cell = sender as? UICollectionViewCell {
                selectedIndexPath = collectionView.indexPath(for: cell)
            }
            
            if selectedIndexPath == nil {
                let selectedIndexPath = collectionView.indexPathsForSelectedItems?.first
            }
            
            guard let indexPath = selectedIndexPath else { return }
            
            let selectedIndex = indexPath.item
            let selectedPhoto = photos[selectedIndex]
            
            destination.currentImage = images[selectedPhoto.id]
            destination.remoteURL = selectedPhoto.remoteURL
            destination.appliedFilters = selectedPhoto.filters
            
            destination.onPhotoDeleted = { [weak self] in
                guard let self = self else { return }
                
                self.images.removeValue(forKey: selectedPhoto.id)
                self.photos.remove(at: selectedIndex)
                self.saveLibrary()
                self.collectionView.deleteItems(at: [IndexPath(row: selectedIndex, section: 0)])
            }
            
            destination.onPhotoUpdated = { [weak self] newImage, newFilters in
                guard let self = self else { return }
                
                var updatedPhoto = self.photos[selectedIndex]
                updatedPhoto.filters = newFilters
                
                self.photos[selectedIndex] = updatedPhoto
                self.images[updatedPhoto.id] = newImage
                self.saveLibrary()
                self.collectionView.reloadItems(at: [IndexPath(row: selectedIndex, section: 0)])
            }
        }
    }
    
    // MARK: - Persistencia
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    private func saveLibrary() {
        let fileManager = FileManager.default
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask) [0]
        let jsonURL = documentsURL.appendingPathComponent("gallery.json")
        
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        
        let persistendPhotos = photos.filter { !$0.remoteURL.isEmpty}
        
        do {
            let data = try encoder.encode(persistendPhotos)
            try data.write(to: jsonURL)
        } catch {
            print("Error guardando JSON:", error)
        }
    }
    
    private func loadLibrary() {
        let fileManager = FileManager.default
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask) [0]
        let jsonURL = documentsURL.appendingPathComponent("gallery.json")
        
        let decoder = JSONDecoder()
        
        guard let data = try? Data(contentsOf: jsonURL) else {
            photos = []
            return
        }
        
        do {
            photos = try decoder.decode([PersistedPhoto].self, from: data)
        } catch {
            print("Error cargando JSON:", error)
            photos = []
        }
    }
}

