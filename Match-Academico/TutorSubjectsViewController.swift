import UIKit
import Supabase
import Auth
import PostgREST

class TutorSubjectsViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var tableView: UITableView!
    
    // MARK: - Properties
    private var subjects: [TutorSubject] = []
    private var userId: String?
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadSubjects()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadSubjects()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Mis Materias"
        
        // Configurar table view
        tableView.delegate = self
        tableView.dataSource = self
        
        // Botón para agregar materia
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(addSubjectTapped)
        )
    }
    
    @objc private func addSubjectTapped() {
        performSegue(withIdentifier: "showAddSubject", sender: nil)
    }
    
    // MARK: - Load Data
    private func loadSubjects() {
        Task {
            // Obtener usuario actual
            guard let session = try? await SupabaseManager.shared.client.auth.session else {
                await MainActor.run {
                    self.showAlert(message: "No hay una sesión de usuario activa.")
                }
                return
            }
            
            let user = session.user
            
            userId = user.id.uuidString
            
            do {
                let loadedSubjects: [TutorSubject] = try await SupabaseManager.shared.client
                    .from("tutor_subjects")
                    .select()
                    .eq("tutor_id", value: user.id.uuidString)
                    .execute()
                    .value
                
                await MainActor.run {
                    self.subjects = loadedSubjects
                    self.tableView.reloadData()
                }
                
            } catch {
                await MainActor.run {
                    self.showAlert(message: "Error al cargar materias: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Delete Subject
    private func deleteSubject(at indexPath: IndexPath) {
        let subject = subjects[indexPath.row]
        
        Task {
            do {
                try await SupabaseManager.shared.client
                    .from("tutor_subjects")
                    .delete()
                    .eq("id", value: subject.id)
                    .execute()
                
                await MainActor.run {
                    self.subjects.remove(at: indexPath.row)
                    self.tableView.deleteRows(at: [indexPath], with: .fade)
                    self.showAlert(message: "Materia eliminada")
                }
                
            } catch {
                await MainActor.run {
                    self.showAlert(message: "Error al eliminar: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showAddSubject",
           let addVC = segue.destination as? AddSubjectViewController {
            addVC.userId = userId
        } else if segue.identifier == "showEditSubject",
                  let editVC = segue.destination as? AddSubjectViewController,
                  let indexPath = tableView.indexPathForSelectedRow {
            editVC.userId = userId
            editVC.subjectToEdit = subjects[indexPath.row]
        }
    }
    
    // MARK: - Helpers
    private func showAlert(message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UITableViewDelegate & DataSource
extension TutorSubjectsViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return subjects.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SubjectCell", for: indexPath)
        let subject = subjects[indexPath.row]
        
        // Configurar celda
        cell.textLabel?.text = subject.subjectName
        cell.detailTextLabel?.text = "\(subject.modality) • \(subject.availableDays.joined(separator: ", "))"
        cell.accessoryType = .disclosureIndicator
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        performSegue(withIdentifier: "showEditSubject", sender: nil)
    }
    
    func tableView(_ tableView: UITableView,
                   commit editingStyle: UITableViewCell.EditingStyle,
                   forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let alert = UIAlertController(
                title: "Eliminar Materia",
                message: "¿Estás seguro de eliminar esta materia?",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
            alert.addAction(UIAlertAction(title: "Eliminar", style: .destructive) { [weak self] _ in
                self?.deleteSubject(at: indexPath)
            })
            present(alert, animated: true)
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 60
    }
}
