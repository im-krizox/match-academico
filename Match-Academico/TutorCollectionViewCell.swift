import UIKit

class TutorCollectionViewCell: UICollectionViewCell {
    
    // MARK: - IBOutlets
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var subjectLabel: UILabel!
    @IBOutlet weak var modalityLabel: UILabel!
    @IBOutlet weak var favoriteButton: UIButton!
    
    // MARK: - Properties
    var onFavoriteTapped: (() -> Void)?
    private var isFavorite = false

    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Configurar la celda
        contentView.layer.cornerRadius = 12
        contentView.layer.borderWidth = 1
        contentView.layer.borderColor = UIColor.systemGray5.cgColor
        contentView.backgroundColor = .systemBackground
        
        // Sombra
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOffset = CGSize(width: 0, height: 2)
        layer.shadowRadius = 4
        layer.shadowOpacity = 0.1
        layer.masksToBounds = false
        
        // Imagen circular
        profileImageView.layer.cornerRadius = profileImageView.frame.width / 2
        profileImageView.clipsToBounds = true
        profileImageView.layer.borderWidth = 2
        profileImageView.layer.borderColor = UIColor.systemBlue.cgColor
        
        // Configurar botón de favorito
        favoriteButton.setImage(UIImage(systemName: "heart"), for: .normal)
        favoriteButton.setImage(UIImage(systemName: "heart.fill"), for: .selected)
        favoriteButton.tintColor = .systemRed
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        // Actualizar radio de la imagen (por si cambia el tamaño)
        profileImageView.layer.cornerRadius = profileImageView.frame.width / 2
    }
    
    // MARK: - Configuration
    func configure(with tutor: TutorProfile, isFavorite: Bool) {
        nameLabel.text = tutor.profile.fullName
        subjectLabel.text = tutor.mainSubject?.subjectName ?? "Sin materias"
        
        if let modality = tutor.mainSubject?.modality {
            modalityLabel.text = modality.capitalized
        } else {
            modalityLabel.text = ""
        }
        
        self.isFavorite = isFavorite
        favoriteButton.isSelected = isFavorite
        
        // Por ahora dejamos la imagen por defecto
        // En futuras mejoras podemos cargar desde URL
        profileImageView.image = UIImage(systemName: "person.circle.fill")
        profileImageView.tintColor = .systemGray3
    }
    
    // MARK: - Actions
    @IBAction func favoriteButtonTapped(_ sender: UIButton) {
        onFavoriteTapped?()
    }
}
