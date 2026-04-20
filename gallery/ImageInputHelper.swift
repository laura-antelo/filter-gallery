//
//  ImageInputHelper.swift
//  gallery
//
//  Created by Laura Antelo Gonzalez on 17/4/26.
//

import UIKit
import PhotosUI

class ImageInputHelper: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate, PHPickerViewControllerDelegate {
    weak var viewController: UIViewController?
    var onImagePicked: ((UIImage, String?) -> Void)?
    
    init(viewController: UIViewController){
        self.viewController = viewController
        super.init()
    }
    
    func showOptions(from sourceView: UIView) {
        let alert = UIAlertController(title: "Añadir Imagen", message: "Elige una opción", preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: "URL", style: .default) { _ in
            self.addPhotoFromURL()
        })
        alert.addAction(UIAlertAction(title: "Galería", style: .default) { _ in
            self.openGallery()
        })
        
        alert.addAction(UIAlertAction(title: "Cámara", style: .default) { _ in
            self.openCamera()
        })
        
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
                        
        if let popover = alert.popoverPresentationController {
            popover.sourceView = sourceView
            popover.sourceRect = sourceView.bounds
        }
        
        viewController?.present(alert, animated: true)
    }
    
    // MARK: - URL
    
    private func addPhotoFromURL() {
        let alert = UIAlertController(
            title: "Decargar foto",
            message: "Introduce la URL de la imagen",
            preferredStyle: .alert)
        
        alert.addTextField{ textField in
            textField.placeholder = "URL de la imagen"
            textField.autocapitalizationType = .none
            textField.autocorrectionType = .no
            textField.keyboardType = .URL
        }
        
        let cancelAction = UIAlertAction(title: "Cancelar", style: .cancel)
        
        let acceptAction = UIAlertAction(title: "Aceptar", style: .default) { _ in
            guard let urlString = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines), !urlString.isEmpty else {
                
                let errorAlert = UIAlertController(title: "Error", message: "Debes introducir una URL", preferredStyle: .alert)
                
                errorAlert.addAction(UIAlertAction(title: "OK", style: .default))
                
                self.viewController?.present(errorAlert, animated: true)
                
                return
            }
            
            Task {
                let image = await self.descargarImagen(urlString: urlString)
                
                await MainActor.run {
                    if let image = image {
                        self.onImagePicked?(image, urlString)
                    } else {
                        let errorAlert = UIAlertController(title: "Error", message: "No se pudo descargar la imagen", preferredStyle: .alert)
                        errorAlert.addAction(UIAlertAction(title: "Aceptar", style: .default))
                        self.viewController?.present(errorAlert, animated: true)
                    }
                }
            }
        }
        
        alert.addAction(cancelAction)
        alert.addAction(acceptAction)
        
        viewController?.present(alert, animated: true)
    }
    
    func descargarImagen(urlString: String) async -> UIImage? {
        guard let url = URL(string: urlString) else {
            return nil
        }
        
        guard let (data, response) = try? await URLSession.shared.data(from: url) else {
            return nil
        }
        
        if let httpResponse = response as? HTTPURLResponse,
           !(200...299).contains(httpResponse.statusCode){
            return nil
        }
        
        return UIImage(data: data)
    }
    
    // MARK: - Galería
    
    private func openGallery(){
        var configuration = PHPickerConfiguration()
        configuration.selectionLimit = 1
        configuration.filter = .images
        
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        viewController?.present(picker, animated: true)
    }
    
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        
        guard let result = results.first else { return }
        
        result.itemProvider.loadObject(ofClass: UIImage.self) { image, _ in
            DispatchQueue.main.async {
                if let image = image as? UIImage {
                    self.onImagePicked?(image, "")
                }
            }
        }
    }
    
    // MARK: - Cámara
    
    private func openCamera(){
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { return }
        
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = self
        viewController?.present(picker, animated: true)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        picker.dismiss(animated: true)
        
        if let image = info[.originalImage] as? UIImage {
            onImagePicked?(image, "")
        }
    }
}
