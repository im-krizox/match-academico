import UIKit
import Supabase
import Auth

class TutorDetailViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var careerLabel: UILabel!
    @IBOutlet weak var semesterLabel: UILabel!
    @IBOutlet weak var bioTextView: UITextView!
    @IBOutlet weak var subjectsTableView: UITableView!
    @IBOutlet weak var requestSessionButton: UIButton!
    @IBOutlet weak var favoriteButton: UIButton!
    @IBOutlet weak var tableViewHeightConstraint: NSLayoutConstraint!
    
    // MARK: - Properties
    var tutor: TutorProfile!
    var isFavorite: Bool = false
    private var currentUserId: String?
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadCurrentUser()
        displayTutorInfo()
        checkIfFavorite()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Perfil del Tutor"
        
        // Imagen circular
        profileImageView.layer.cornerRadius = profileImageView.frame.width / 2
        profileImageView.clipsToBounds = true
        profileImageView.layer.borderWidth = 3
        profileImageView.layer.borderColor = UIColor.systemBlue.cgColor
        
        // Biografía
        bioTextView.layer.cornerRadius = 8
        bioTextView.layer.borderWidth = 1
        bioTextView.layer.borderColor = UIColor.systemGray4.cgColor
        bioTextView.isEditable = false
        
        // Table View
        subjectsTableView.delegate = self
        subjectsTableView.dataSource = self
        subjectsTableView.isScrollEnabled = false
        
        // Botones
        requestSessionButton.layer.cornerRadius = 10
        requestSessionButton.clipsToBounds = true
        
        favoriteButton.layer.cornerRadius = 10
        favoriteButton.clipsToBounds = true
        
        updateFavoriteButton()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateTableViewHeight()
        profileImageView.layer.cornerRadius = profileImageView.frame.width / 2
    }
    
    private func updateTableViewHeight() {
        tableViewHeightConstraint.constant = subjectsTableView.contentSize.height
    }
    
    private func loadCurrentUser() {
        Task {
            do {
                let user = try await SupabaseManager.shared.client.auth.session.user
                currentUserId = user.id.uuidString
                
                // Verificar si el usuario está viendo su propio perfil
                if currentUserId == tutor.profile.id {
                    await MainActor.run {
                        requestSessionButton.isHidden = true
                        favoriteButton.isHidden = true
                    }
                }
            } catch {
                print("Error loading user: \(error)")
            }
        }
    }
    
    private func displayTutorInfo() {
        nameLabel.text = tutor.profile.fullName
        careerLabel.text = tutor.profile.career ?? "Sin carrera"
        
        if let semester = tutor.profile.semester, semester > 0 {
            semesterLabel.text = "Semestre \(semester)"
        } else {
            semesterLabel.text = ""
        }
        
        if let bio = tutor.profile.bio, !bio.isEmpty {
            bioTextView.text = bio
        } else {
            bioTextView.text = "Este tutor no ha agregado una biografía."
            bioTextView.textColor = .systemGray
        }
        
        // Imagen por defecto
        profileImageView.image = UIImage(systemName: "person.circle.fill")
        profileImageView.tintColor = .systemGray3
        
        subjectsTableView.reloadData()
        updateTableViewHeight()
    }
    
    private func updateFavoriteButton() {
        if isFavorite {
            favoriteButton.setTitle("Quitar de Favoritos", for: .normal)
            favoriteButton.backgroundColor = .systemGray
        } else {
            favoriteButton.setTitle("Agregar a Favoritos", for: .normal)
            favoriteButton.backgroundColor = .systemBlue
        }
    }
    
    private func checkIfFavorite() {
        guard let userId = currentUserId else { return }
        
        Task {
            do {
                struct FavoriteCheck: Codable {
                    let id: String
                }
                
                let response: [FavoriteCheck] = try await SupabaseManager.shared.client
                    .from("favorites")
                    .select("id")
                    .eq("student_id", value: userId)
                    .eq("tutor_id", value: tutor.profile.id)
                    .execute()
                    .value
                
                await MainActor.run {
                    isFavorite = !response.isEmpty
                    updateFavoriteButton()
                }
            } catch {
                print("Error checking favorite: \(error)")
            }
        }
    }
    
    // MARK: - Actions
    @IBAction func requestSessionButtonTapped(_ sender: UIButton) {
        performSegue(withIdentifier: "showRequestSession", sender: nil)
    }
    
    @IBAction func favoriteButtonTapped(_ sender: UIButton) {
        toggleFavorite()
    }
    
    // MARK: - Favorites
    private func toggleFavorite() {
        guard let userId = currentUserId else { return }
        
        let activityIndicator = showLoadingIndicator()
        
        Task {
            do {
                if isFavorite {
                    // Eliminar de favoritos
                    try await SupabaseManager.shared.client
                        .from("favorites")
                        .delete()
                        .eq("student_id", value: userId)
                        .eq("tutor_id", value: tutor.profile.id)
                        .execute()
                    
                    await MainActor.run {
                        activityIndicator.stopAnimating()
                        activityIndicator.removeFromSuperview()
                        isFavorite = false
                        updateFavoriteButton()
                        showAlert(message: "Eliminado de favoritos")
                    }
                } else {
                    // Agregar a favoritos
                    struct FavoriteInsert: Codable {
                        let student_id: String
                        let tutor_id: String
                    }
                    
                    let favoriteData = FavoriteInsert(
                        student_id: userId,
                        tutor_id: tutor.profile.id
                    )
                    
                    try await SupabaseManager.shared.client
                        .from("favorites")
                        .insert(favoriteData)
                        .execute()
                    
                    await MainActor.run {
                        activityIndicator.stopAnimating()
                        activityIndicator.removeFromSuperview()
                        isFavorite = true
                        updateFavoriteButton()
                        showAlert(message: "Agregado a favoritos")
                    }
                }
            } catch {
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showAlert(message: "Error: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showRequestSession",
           let requestVC = segue.destination as? RequestSessionViewController {
            requestVC.tutor = tutor
        }
    }
    
    // MARK: - Helpers
    private func showLoadingIndicator() -> UIActivityIndicatorView {
        let activityIndicator = UIActivityIndicatorView(style: .large)
        activityIndicator.center = view.center
        activityIndicator.startAnimating()
        view.addSubview(activityIndicator)
        return activityIndicator
    }
    
    private func showAlert(message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UITableViewDelegate & DataSource
extension TutorDetailViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return tutor.subjects.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SubjectDetailCell", for: indexPath)
        let subject = tutor.subjects[indexPath.row]
        
        cell.textLabel?.text = subject.subjectName
        cell.textLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        
        let details = "\(subject.modality.capitalized) • \(subject.availableDays.joined(separator: ", ")) • \(subject.availableHours)"
        cell.detailTextLabel?.text = details
        cell.detailTextLabel?.font = .systemFont(ofSize: 14)
        cell.detailTextLabel?.textColor = .systemGray
        cell.detailTextLabel?.numberOfLines = 0
        
        cell.selectionStyle = .none
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
    
    func tableView(_ tableView: UITableView, estimatedHeightForRowAt indexPath: IndexPath) -> CGFloat {
        return 60
    }
}
