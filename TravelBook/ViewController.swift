//
//  ViewController.swift
//  TravelBook
//
//  Created by Mehmet Kadir Güngör on 2.10.2025.
//

import UIKit
import MapKit
import CoreLocation
import CoreData

class ViewController: UIViewController, MKMapViewDelegate, CLLocationManagerDelegate{
    
    @IBOutlet weak var nameText: UITextField!
    @IBOutlet weak var commentText: UITextField!
    @IBOutlet weak var mapView: MKMapView!

    
    //Herhangi bir lokasyon-konum bilgisi gereken şeylerde CLLocationManager() kullanmak gerekiyor.
    var locationManager = CLLocationManager()
    var chosenLatitude = Double()
    var chosenLongitude = Double()
    
    var selectedTitle = ""
    var selectedTitleID : UUID?
    
    var annotationTitle = ""
    var annotationSubtitle = ""
    var annotationLatitude = Double()
    var annotationLongitude = Double()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        
        mapView.delegate = self
        locationManager.delegate = self
        
        //konum verisinin ne kadar ayrıntılı olduğunu belirtmek için desiredAccuracy kullanacağız.
        //kCLLocationAccuracyBest konumun en ayrıntısına kadar verir ama pilden fazla harcayabilir ona göre dezavantajları da olabiliyor.
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        //sadece uygulamayı kullanırken konum bilgisi istenir always olanını kullanırsak insanlar bu durumdan rahatsız olabilir o yüzden always olanının çok kullanılması önerilmiyor.
        locationManager.requestWhenInUseAuthorization()
        //kullanıcı konum iznini verdiğinde bu komutla konumu öğrenmiş oluyoruz.
        locationManager.startUpdatingLocation()
        
        let gestureRecognizer = UILongPressGestureRecognizer(target: self, action: #selector(chooseLocation(gestureRecognizer:)))
        //3 saniye basarsa bu uzun süre basmayı algıla anlamına geliyor.
        gestureRecognizer.minimumPressDuration = 3
        //map görüntümüze tanımladığımız uzun süre basma efektini eklemiş oluyoruz.
        mapView.addGestureRecognizer(gestureRecognizer)
        
        if selectedTitle != "" {
            //Core Data
            let appDelegate = UIApplication.shared.delegate as! AppDelegate
            let context = appDelegate.persistentContainer.viewContext
            let idString = selectedTitleID!.uuidString
            let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "Places")
            //bu id'ye eşit olanları çağır anlamında
            fetchRequest.predicate = NSPredicate(format: "id = %@", idString)
            fetchRequest.returnsObjectsAsFaults = false

            do{
                let results = try context.fetch(fetchRequest)
                if results.count > 0 {
                    for result in results as! [NSManagedObject] {
                        if let title = result.value(forKey: "title") as? String{
                            annotationTitle = title
                            
                                if let subtitle = result.value(forKey: "subtitle") as? String{
                                    annotationSubtitle = subtitle
                                }
                            
                                    if let latitude = result.value(forKey: "latitude") as? Double{
                                        annotationLatitude = latitude
                                    }
                            
                                        if let longitude = result.value(forKey: "longitude") as? Double{
                                                annotationLongitude = longitude
                                        }
                            let annotation = MKPointAnnotation()
                            annotation.title = annotationTitle
                            annotation.subtitle = annotationSubtitle
                            let coordinate = CLLocationCoordinate2D(latitude: annotationLatitude, longitude: annotationLongitude)
                            annotation.coordinate = coordinate
                            
                            mapView.addAnnotation(annotation)
                            nameText.text = annotationTitle
                            commentText.text = annotationSubtitle
                            
                            locationManager.stopUpdatingLocation()
                            
                            let span = MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                            let region = MKCoordinateRegion(center: coordinate, span: span)
                            
                            mapView.setRegion(region, animated: true)
                        }
                    }
                }
            }catch{
                print("error")
            }
            
            
        } else {
            //Add New Data
        }
        
    }
    
    
    //parametre vermemizin sebebi gestureRecognizer'ın gerçekleşti mi gerçekleşmedi mi mesela kişi uzun süre konuma basmıştır başarılı olur ya da başarısız olur failed veririz ya da çıkmıştır cancelled deriz gibi.
    @objc func chooseLocation(gestureRecognizer: UILongPressGestureRecognizer){
        //tıklanılan yerin koordinatlarını almak istiyoruz.(buna annotation deniyor yani pin)
        //ilk başta gestureRecognizer'ın başlayıp başlamadığını kontrol ediyoruz.
        if gestureRecognizer.state == .began{
            let touchedPoint = gestureRecognizer.location(in: self.mapView)
            //dokunulan noktayı koordinata çevirmemiz gerekiyor. Bu bize dokunulan koordinatları verecek.
            let touchedCoordinates = self.mapView.convert(touchedPoint, toCoordinateFrom: self.mapView)
            
            if let name = nameText.text, name.isEmpty{
                MakeAlert(titleInput: "Hata!", messageInput: "Başlık alanı boş bırakılamaz!")
                return
            }
            
            if let comment = commentText.text, comment.isEmpty{
                MakeAlert(titleInput: "Hata!", messageInput: "Yorum alanı boş bırakılamaz!")
                return
            }
            
            
            
            //yukarıda tanımladığımız değişkenleri üzerine tıkladığımız koordinatın değerlerine atıyoruz.
            chosenLatitude = touchedCoordinates.latitude
            chosenLongitude = touchedCoordinates.longitude
            
            
            //pinleme işlemi için
            let annotation = MKPointAnnotation()
            annotation.coordinate = touchedCoordinates
            annotation.title = nameText.text
            annotation.subtitle = commentText.text
            //pini eklemek için
            self.mapView.addAnnotation(annotation)
            
        }
        
    }
    
    
    //güncellenen konum bilgilerini bize dizi şeklinde veriyor ve güncellendikçe de biz bu bilgilere sahip oluyoruz.(locations: [CLLocation])
    //CLLocation içerisinde enlem ve boylam barındıran bir obje.
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if selectedTitle == ""{
            //CLLocationCoordinate2D konum oluşturmamızı sağlar ve parametre olarak enlem ve boylam bilgisi ister.
            let location = CLLocationCoordinate2D(latitude: locations[0].coordinate.latitude, longitude: locations[0].coordinate.longitude)
            //bir de bu konumu haritada gösterebilmemiz için zoom seviyesi ayarlamamız gerekiyor.
            //haritada gösterdiğimiz bölgenin yüksekliğini ve genişliğini belirten özelliktir.(MKCoordinateSpan)
            //ne kadar küçük olursa o kadar zoomlanmış bir görüntü gelir.
            let span = MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
            //bir de bölge oluşturmamız gerekiyor nereye zoom yapılsın neresi gösterilsin diye
            //bizim oluşturduğumuz location ve span'i parametre olarak giriyoruz.
            let region = MKCoordinateRegion(center: location, span: span)
            //mapView'de bu bölgeyi getirmesi için setRegion özelliğini kullanıyoruz.
            mapView.setRegion(region, animated: true)
        } else {
            //Hiçbir şey yapma
        }
     
    }
    
    func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {

        //kullanıcının yerini bir pinle gösterme anlamına geliyor.
        if annotation is MKUserLocation {
            return nil
        }
        
        let reuseId = "myAnnotation"
        var pinView = mapView.dequeueReusableAnnotationView(withIdentifier: reuseId) as? MKPinAnnotationView
        
        if pinView == nil {
            pinView = MKPinAnnotationView(annotation: annotation, reuseIdentifier: reuseId)
            pinView?.canShowCallout = true
            pinView?.tintColor = UIColor.black
            
            let button = UIButton(type: UIButton.ButtonType.detailDisclosure)
            pinView?.rightCalloutAccessoryView = button
        }else{
            pinView?.annotation = annotation
        }
        
        return pinView
    }
    
    func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl) {
        if selectedTitle != "" {
        
            let requestLocation = CLLocation(latitude: annotationLatitude, longitude: annotationLongitude)
            
            CLGeocoder().reverseGeocodeLocation(requestLocation) { placemarks, error in
                //closure
                
                if let placemark = placemarks{
                    if placemark.count > 0 {
                        let newPlacemark = MKPlacemark(placemark: placemark[0])
                        let item = MKMapItem(placemark: newPlacemark)
                        item.name = self.annotationTitle
                        let launchOptions = [MKLaunchOptionsDirectionsModeKey:MKLaunchOptionsDirectionsModeDriving]
                        item.openInMaps(launchOptions: launchOptions)
                    }
                }
            }
        }
    }
    
    
    @IBAction func saveButtonClicked(_ sender: Any) {
        let appDelegate = UIApplication.shared.delegate as! AppDelegate
        let context = appDelegate.persistentContainer.viewContext
                
        //Core Data’ya yeni bir kayıt (nesne) eklemek için kullanılıyor.
        let newPlace = NSEntityDescription.insertNewObject(forEntityName: "Places", into: context)
        
        newPlace.setValue(nameText.text!, forKey: "title")
        newPlace.setValue(commentText.text!, forKey: "subtitle")
        newPlace.setValue(chosenLatitude, forKey: "latitude")
        newPlace.setValue(chosenLongitude, forKey: "longitude")
        newPlace.setValue(UUID(), forKey: "id")
        
        do {
            try context.save()
            print("success")
        } catch {
            print("error")
        }
        //iOS’ta bildirim (notification) yayınlamanı sağlıyor
        NotificationCenter.default.post(name: NSNotification.Name("newPlace"), object: nil)
        //Bizi bir önceki viewcontroller'a götürür.
        navigationController?.popViewController(animated: true)
        
        
    }
    
    func MakeAlert(titleInput:String, messageInput:String){
        let alert = UIAlertController(title: titleInput, message:messageInput, preferredStyle: UIAlertController.Style.alert)
        let okButton = UIAlertAction(title: "Tamam", style: UIAlertAction.Style.default) { (UIAlertAction) in
            print("button clicked")
        }
        alert.addAction(okButton)
        self.present(alert, animated: true, completion:nil)
    }
}
    

