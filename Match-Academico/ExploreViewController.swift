import UIKit
import Supabase
import Auth

class ExploreViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var searchBar: UISearchBar!
    @IBOutlet weak var collectionView: UICollectionView!
    
    // MARK: - Properties
    private var allTutors: [TutorProfile] = []
    private var filteredTutors: [TutorProfile] = []
    private var favoriteIds: Set<String> = []
    private var currentUserId: String?
    
    private var filters = SearchFilters()
    
    private lazy var emptyStateView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemBackground
        
        let imageView = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        imageView.tintColor = .systemGray3
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        
        let label = UILabel()
        label.text = "No se encontraron tutores"
        label.font = .systemFont(ofSize: 18, weight: .medium)
        label.textColor = .systemGray
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        
        let subtitle = UILabel()
        subtitle.text = "Intenta ajustar los filtros de búsqueda"
        subtitle.font = .systemFont(ofSize: 14)
        subtitle.textColor = .systemGray2
        subtitle.textAlignment = .center
        subtitle.translatesAutoresizingMaskIntoConstraints = false
        
        view.addSubview(imageView)
        view.addSubview(label)
        view.addSubview(subtitle)
        
        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -60),
            imageView.widthAnchor.constraint(equalToConstant: 80),
            imageView.heightAnchor.constraint(equalToConstant: 80),
            
            label.topAnchor.constraint(equalTo: imageView.bottomAnchor, constant: 20),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            subtitle.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 8),
            subtitle.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            subtitle.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
        
        view.isHidden = true
        return view
    }()
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadCurrentUser()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadTutors()
        loadFavorites()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Explorar Tutores"
        
        // Configurar search bar
        searchBar.delegate = self
        searchBar.placeholder = "Buscar por materia..."
        
        // Configurar collection view
        collectionView.delegate = self
        collectionView.dataSource = self
        
        // Layout del collection view
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumInteritemSpacing = 16
        layout.minimumLineSpacing = 16
        layout.sectionInset = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        collectionView.collectionViewLayout = layout
        
        // Botón de filtros - Comentado temporalmente
        /*
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "line.3.horizontal.decrease.circle"),
            style: .plain,
            target: self,
            action: #selector(filterButtonTapped)
        )
        */
        
        // Agregar vista de estado vacío
        view.addSubview(emptyStateView)
        emptyStateView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            emptyStateView.topAnchor.constraint(equalTo: searchBar.bottomAnchor),
            emptyStateView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            emptyStateView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            emptyStateView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    private func loadCurrentUser() {
        Task {
            do {
                let user = try await SupabaseManager.shared.client.auth.session.user
                currentUserId = user.id.uuidString
            } catch {
                print("Error loading user: \(error)")
            }
        }
    }
    
    // Función de filtros comentada temporalmente
    /*
    @objc private func filterButtonTapped() {
        performSegue(withIdentifier: "showFilters", sender: nil)
    }
    */
    
    // MARK: - Load Data
    private func loadTutors() {
        Task {
            do {
                // Obtener todos los perfiles que son tutores
                let profiles: [Profile] = try await SupabaseManager.shared.client
                    .from("profiles")
                    .select()
                    .eq("is_tutor", value: true)
                    .execute()
                    .value
                
                // Obtener todas las materias
                let allSubjects: [TutorSubject] = try await SupabaseManager.shared.client
                    .from("tutor_subjects")
                    .select()
                    .execute()
                    .value
                
                // Combinar perfiles con sus materias
                var tutors: [TutorProfile] = []
                for profile in profiles {
                    let tutorSubjects = allSubjects.filter { $0.tutorId == profile.id }
                    if !tutorSubjects.isEmpty {
                        tutors.append(TutorProfile(profile: profile, subjects: tutorSubjects))
                    }
                }
                
                await MainActor.run {
                    self.allTutors = tutors
                    self.applyFilters()
                }
                
            } catch {
                await MainActor.run {
                    showAlert(message: "Error al cargar tutores: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func loadFavorites() {
        guard let userId = currentUserId else { return }
        
        Task {
            do {
                let favorites: [Favorite] = try await SupabaseManager.shared.client
                    .from("favorites")
                    .select()
                    .eq("student_id", value: userId)
                    .execute()
                    .value
                
                await MainActor.run {
                    self.favoriteIds = Set(favorites.map { $0.tutorId })
                    self.collectionView.reloadData()
                }
                
            } catch {
                print("Error loading favorites: \(error)")
            }
        }
    }
    
    // MARK: - Filtering
    private func applyFilters() {
        filteredTutors = allTutors.filter { tutor in
            // Filtro por texto de búsqueda
            if !filters.searchText.isEmpty {
                let searchLower = filters.searchText.lowercased()
                let matchesName = tutor.profile.fullName.lowercased().contains(searchLower)
                let matchesSubject = tutor.subjects.contains { subject in
                    subject.subjectName.lowercased().contains(searchLower) ||
                    subject.topics.contains { $0.lowercased().contains(searchLower) }
                }
                
                if !matchesName && !matchesSubject {
                    return false
                }
            }
            
            // Filtro por modalidad
            if let modality = filters.modality {
                let hasModality = tutor.subjects.contains { subject in
                    subject.modality == modality || subject.modality == "ambos"
                }
                if !hasModality {
                    return false
                }
            }
            
            // Filtro por días
            if !filters.selectedDays.isEmpty {
                let hasDays = tutor.subjects.contains { subject in
                    !filters.selectedDays.isDisjoint(with: Set(subject.availableDays))
                }
                if !hasDays {
                    return false
                }
            }
            
            return true
        }
        
        // Actualizar UI
        emptyStateView.isHidden = !filteredTutors.isEmpty
        collectionView.isHidden = filteredTutors.isEmpty
        collectionView.reloadData()
        
        // Actualizar badge del botón de filtros
        updateFilterButton()
    }
    
    private func updateFilterButton() {
        // Función comentada temporalmente
        /*
        if filters.isActive {
            navigationItem.rightBarButtonItem?.image = UIImage(systemName: "line.3.horizontal.decrease.circle.fill")
        } else {
            navigationItem.rightBarButtonItem?.image = UIImage(systemName: "line.3.horizontal.decrease.circle")
        }
        */
    }
    
    // MARK: - Favorites
    private func toggleFavorite(tutorId: String) {
        guard let userId = currentUserId else { return }
        
        let isFavorite = favoriteIds.contains(tutorId)
        
        Task {
            do {
                if isFavorite {
                    // Eliminar de favoritos
                    try await SupabaseManager.shared.client
                        .from("favorites")
                        .delete()
                        .eq("student_id", value: userId)
                        .eq("tutor_id", value: tutorId)
                        .execute()
                    
                    await MainActor.run {
                        favoriteIds.remove(tutorId)
                        collectionView.reloadData()
                    }
                } else {
                    // Agregar a favoritos - CORREGIDO
                    struct FavoriteInsert: Codable {
                        let student_id: String
                        let tutor_id: String
                    }
                    
                    let favoriteData = FavoriteInsert(
                        student_id: userId,
                        tutor_id: tutorId
                    )
                    
                    try await SupabaseManager.shared.client
                        .from("favorites")
                        .insert(favoriteData)
                        .execute()
                    
                    await MainActor.run {
                        favoriteIds.insert(tutorId)
                        collectionView.reloadData()
                    }
                }
            } catch {
                await MainActor.run {
                    showAlert(message: "Error al actualizar favoritos: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showTutorDetail",
           let detailVC = segue.destination as? TutorDetailViewController,
           let indexPath = collectionView.indexPathsForSelectedItems?.first {
            let tutor = filteredTutors[indexPath.item]
            detailVC.tutor = tutor
            detailVC.isFavorite = favoriteIds.contains(tutor.profile.id)
        }
        // Filtros comentados temporalmente
        /*
        else if segue.identifier == "showFilters",
                  let filtersVC = segue.destination as? FiltersViewController {
            filtersVC.currentFilters = filters
            filtersVC.onFiltersApplied = { [weak self] newFilters in
                self?.filters = newFilters
                self?.applyFilters()
            }
        }
        */
    }
    
    // MARK: - Helpers
    private func showAlert(message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UICollectionViewDelegate & DataSource
extension ExploreViewController: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return filteredTutors.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "TutorCell", for: indexPath) as! TutorCollectionViewCell
        
        let tutor = filteredTutors[indexPath.item]
        let isFavorite = favoriteIds.contains(tutor.profile.id)
        
        cell.configure(with: tutor, isFavorite: isFavorite)
        cell.onFavoriteTapped = { [weak self] in
            self?.toggleFavorite(tutorId: tutor.profile.id)
        }
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        performSegue(withIdentifier: "showTutorDetail", sender: nil)
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let padding: CGFloat = 16
        let availableWidth = collectionView.frame.width - (padding * 3)
        let width = availableWidth / 2
        return CGSize(width: width, height: 220)
    }
}

// MARK: - UISearchBarDelegate
extension ExploreViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        filters.searchText = searchText
        applyFilters()
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        filters.searchText = ""
        searchBar.resignFirstResponder()
        applyFilters()
    }
}
