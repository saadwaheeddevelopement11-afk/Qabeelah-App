//
//  LocationVC.swift
//  Qabeela
//
//  Created by macbook pro on 11/07/2024.
//

import UIKit

class LocationVC: QabeelaBaseViewController {
    
    @IBOutlet weak var cityNamesTbl: UITableView!

    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        
        cityNamesTbl.delegate = self
        cityNamesTbl.dataSource = self
    }
    
    @IBAction func backtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    @IBAction func confirmBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

extension LocationVC: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 5
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CitiesTableViewCell") as? CitiesTableViewCell else {return UITableViewCell()}
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        print("\(indexPath.row)")
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 60
    }
}
