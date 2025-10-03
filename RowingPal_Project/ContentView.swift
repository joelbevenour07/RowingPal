
//
//  ContentView.swift
//  RowingPal_Project
//
//  Created by Joel Bevenour on 2/3/25.
import Combine
import SwiftUI
import SwiftData
import CoreBluetooth
import Concept2_SDK

// MARK: - UIViewController Representable Wrapper
struct IdentifiablePerformanceMonitor: Identifiable {
    let id: String
    let monitor: PerformanceMonitor

    init(monitor: PerformanceMonitor) {
        self.id = monitor.peripheralIdentifier
        self.monitor = monitor
    }
}

/// Wraps the BluetoothViewController for use in SwiftUI.
struct BluetoothViewControllerRepresentable: UIViewControllerRepresentable {
    @Binding var isBluetoothEnabled: Bool
    
    func makeUIViewController(context: Context) -> BluetoothViewController {
        
        return BluetoothViewController()
    }
    
    func updateUIViewController(_ uiViewController: BluetoothViewController, context: Context) {
        // Optionally update the view controller if needed.
    }
}

// MARK: - BluetoothViewController

/// A UIViewController that leverages the SDK’s built-in BluetoothManager and delegates.
/// The SDK’s CentralManagerDelegate (and other related classes) handle scanning, connecting,
/// and peripheral discovery.
class BluetoothViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // The SDK’s BluetoothManager should already be configured with its own delegate.
        // Optionally, trigger any SDK-based actions here.
    }
    
    @IBAction func stopScanningButtonTapped(_ sender: UIButton) {
        BluetoothManager.stopScanningForPerformanceMonitors()
    }
    
    @IBAction func disconnectButtonTapped(_ sender: UIButton) {
        if let connectedMonitor = getConnectedPerformanceMonitor() {
            BluetoothManager.disconnectPerformanceMonitor(performanceMonitor: connectedMonitor)
        }
    }
    
    /// Returns the currently connected performance monitor using the SDK’s store.
    func getConnectedPerformanceMonitor() -> PerformanceMonitor? {
        for monitor in BluetoothManager.performanceMonitors.value{
            if monitor.isConnected{
                return monitor
            }
        }
        return nil
    }
}

// MARK: - BluetoothViewModel

/// The view model bridges the SDK’s Bluetooth functionality to SwiftUI.
/// It listens for notifications from the SDK’s delegate (e.g., performance monitor state changes)
/// and exposes discovered peripherals and Bluetooth state.
class BluetoothViewModel: ObservableObject {
    public var lastRowState: RowingState? = nil
    @Published public var inProgress = false
    public var lastWorkoutState : WorkoutState? = nil
    @Published var isBluetoothEnabled = false
    @Published var connectedPerformanceMonitor: PerformanceMonitor?
    @Published var performanceMonitors: [IdentifiablePerformanceMonitor] = []
    @Published var remainingDistance: Double = 0.0
    private var updateTimer: AnyCancellable?

    private var cancellables = Set<AnyCancellable>()
    
    @Published var workoutState: WorkoutState?
    
   // private var rowingStateObserver: (any Disposable)?

    private var isReadyObserver: (any Disposable)?
    
    var observers: [String: any Disposable] = [:]

        // … your initializer and notification observers …
    init() {
            // Use the attach method on isReady to observe changes.
            isReadyObserver = BluetoothManager.isReady.attach { [weak self] newValue in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    if newValue && self.isBluetoothEnabled {
                        print("BluetoothManager is now ready; scanning...")
                        BluetoothManager.scanForPerformanceMonitors()
                        self.startUpdatingMonitors()
                        print("Performance monitors: \(self.performanceMonitors)")
                    }
                }
            }
        }
    
    private func recalcRemaining(_ m: PerformanceMonitor) {
        let rowed  = m.totalWorkDistance.value
        let target = m.projectedWorkDistance.value
        self.remainingDistance = max(0, target - rowed)
      }

    
    private func startUpdatingMonitors() {
            updateTimer?.cancel() // cancel any previous timer
            updateTimer = Timer.publish(every: 1.0, on: .main, in: .common)
                .autoconnect()
                .sink { [weak self] _ in
                    guard let self = self else { return }
                    self.performanceMonitors = BluetoothManager.performanceMonitors.value.map {
                        IdentifiablePerformanceMonitor(monitor: $0)
                        
                    }
//                    if(connectedPerformanceMonitor != nil){
//                        connectedPerformanceMonitor!.rowingState.attach { newState in
//                            DispatchQueue.main.async {
//                                print("Updated state: \(newState)")
//                                // Your UI will update if you bind to connectedPerformanceMonitor.distance.value
//                            }
//                        }
//                        connectedPerformanceMonitor!.distance.attach { newDistance in
//                            DispatchQueue.main.async {
//                                print("Updated distance: \(newDistance)")
//                                // Your UI will update if you bind to connectedPerformanceMonitor.distance.value
//                            }
//                        }
//                    }
                    if let monitor = connectedPerformanceMonitor {
                        observers["distance"] = monitor.distance.attach { newDistance in
                            DispatchQueue.main.async {
                                //print("Updated distance: \(newDistance)")
                                // Update your UI accordingly
                            }
                        }
                    }
                    if let monitor = connectedPerformanceMonitor {
                        observers["rowingState"] = monitor.rowingState.attach { newState in
                            DispatchQueue.main.async {
                                
                                if(newState != nil && newState != self.lastRowState){
                                    self.lastRowState = newState
                                    print("Updated State: \(newState!)")
                                    // Update your UI accordingly
                                }
                            }
                        }
                    }
                    
                    if let monitor = connectedPerformanceMonitor {
                        observers["workoutType"] = monitor.workoutType.attach { newType in
                            DispatchQueue.main.async {
                                if(newType != nil){
                                    //print("Updated Workout Type: \(newType!)")
                                    // Update your UI accordingly
                                }
                            }
                        }
                    }
                    
                    if let monitor = connectedPerformanceMonitor {
                        observers["workoutState"] = monitor.workoutState.attach { newWState in
                            DispatchQueue.main.async {
                                //print(self.inProgress)
                                if(newWState != nil && newWState != self.lastWorkoutState){
                                    self.lastWorkoutState = newWState
                                    print("Updated Workout State: \(newWState!)")

                                    // Update your UI accordingly
                                    if (newWState! != .WaitToBegin && newWState! != .Terminate && newWState != .Rearm){
                                        print("ITSTRUENOW")
                                        self.inProgress = true
                                    }
                                    else{
                                        print("ITSNOWFALSE")
                                        self.inProgress = false
                                    }
                                    
                                    
                                }
                            }
                        }
                    }
                    
                    if let monitor = connectedPerformanceMonitor {
                        observers["strokeState"] = monitor.strokeState.attach { newStrokeState in
                            DispatchQueue.main.async {
                                if(newStrokeState != nil){
                                    //print("Updated Stroke State: \(newStrokeState!)")
                                    // Update your UI accordingly
                                }
                            }
                        }
                    }
                    
                    if let monitor = connectedPerformanceMonitor {
                        observers["restTime"] = monitor.restTime.attach { newrestTime in
                            DispatchQueue.main.async {
                                if(newrestTime != 0){
                                    //print("Updated Rest time: \(newrestTime)")
                                    // Update your UI accordingly
                                }
                            }
                        }
                    }
                    
                    if let monitor = connectedPerformanceMonitor {
                        observers["projectedWorkDistance"] = monitor.totalWorkDistance.attach { totalworkdist in
                            DispatchQueue.main.async {
                                if(totalworkdist != 0){
                                    self.remainingDistance = totalworkdist
                                    //print("Total Work Distance: \(totalworkdist)")
                                    // Update your UI accordingly
                                }
                            }
                        }
                    }
                    
                    if let monitor = connectedPerformanceMonitor {
                        observers["strokeDistance"] = monitor.strokeDistance.attach { strokedist in
                            DispatchQueue.main.async {
                                if(strokedist != 0){
                                    //print("Stroke Distance: \(strokedist)")
                                    // Update your UI accordingly
                                }
                            }
                        }
                    }
                    

                    
                    

                }
        }
        
        private func stopUpdatingMonitors() {
            updateTimer?.cancel()
            updateTimer = nil
        }
    
        // Connect using a PerformanceMonitor directly
    func connect(monitor: PerformanceMonitor) {
        
        BluetoothManager.connectPerformanceMonitor(performanceMonitor: monitor)
        connectedPerformanceMonitor = monitor

//        // watch both the target and the rowed distance
//        observers["distance"] = monitor.totalWorkDistance.attach { [weak self] _ in
//              DispatchQueue.main.async { self?.recalcRemaining(monitor) }
//            }
//            // if you want to catch the moment they choose the workout
//        _ = monitor.projectedWorkDistance.attach { [weak self] _ in
//              DispatchQueue.main.async { self?.recalcRemaining(monitor) }
//            }

       
    }
        
    func disconnect() {
        
        if let monitor = connectedPerformanceMonitor {
            BluetoothManager.disconnectPerformanceMonitor(performanceMonitor: monitor)
        
        }
    }
    

    
    func toggleBluetooth() {
        
        
        
        if isBluetoothEnabled {
            print("disconnecting...")
            isBluetoothEnabled = false
            
            disconnect()
            stopUpdatingMonitors()
            
        } else {
            print("connecting...")
            isBluetoothEnabled = true
            
            if(BluetoothManager.isReady.value){
                print("scanning...")
                BluetoothManager.scanForPerformanceMonitors()
                startUpdatingMonitors()
                print(performanceMonitors)
            }
        }
    }
        
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}



// MARK: - ContentView

/// The main SwiftUI view for the app.
struct ContentView: View {
  @StateObject var bluetoothViewModel = BluetoothViewModel()

  var body: some View {
    NavigationView {
      Group {
        if bluetoothViewModel.inProgress {
            InProgressView(bluetoothViewModel: bluetoothViewModel)
            .id("inProgress")
            .transition(.slide)
        } else {
          // Pass the SAME instance here:
          ConnectView(bluetoothViewModel: bluetoothViewModel)
            .id("connect")
            .transition(.slide)
        }
      }
      .animation(.easeInOut, value: bluetoothViewModel.inProgress)
    }
  }
}
    


struct InProgressView: View {
    @ObservedObject var bluetoothViewModel: BluetoothViewModel
    // Example values, you can replace these with your real data
    
    
    
    var body: some View {
        
        let secondsLeftCurrentPace: Double = ((bluetoothViewModel.connectedPerformanceMonitor!.currentPace.value))
        
        let curminutes = Int(secondsLeftCurrentPace) / 60
        let curseconds = Int(secondsLeftCurrentPace) % 60
        
        let secondsLeftavg: Double = ((bluetoothViewModel.connectedPerformanceMonitor!.averagePace.value))
        
        let avgminutes = Int(secondsLeftavg) / 60
        let avgseconds = Int(secondsLeftavg) % 60
        let strokeDist = String(Double(round(100 * (bluetoothViewModel.connectedPerformanceMonitor!.strokeDistance.value * 0.1))/100))
        let StrokeRecovery = bluetoothViewModel.connectedPerformanceMonitor!.strokeRecoveryTime.value
        let CurrSpeed = bluetoothViewModel.connectedPerformanceMonitor!.speed.value
        let newtons = bluetoothViewModel.connectedPerformanceMonitor!.peakDriveForce.value * 4.44822
        let totalCalories = String(Int(bluetoothViewModel.connectedPerformanceMonitor!.totalCalories.value))
        let drivelength = bluetoothViewModel.connectedPerformanceMonitor!.driveLength.value
        let workPerStroke = bluetoothViewModel.connectedPerformanceMonitor!.workPerStroke.value
        let strokerate = String(bluetoothViewModel.connectedPerformanceMonitor!.strokeRate.value)
        let topValues = [String(format: "%d:%02d", curminutes, curseconds) + " /500m", String(bluetoothViewModel.connectedPerformanceMonitor!.strokePower.value) + " Watts", String(bluetoothViewModel.connectedPerformanceMonitor!.strokeCalories.value) + " cal/hr" , String(format: "%d:%02d", avgminutes, avgseconds) + " avg /500m", "Stroke Rate: " + strokerate + " spm", String(totalCalories + " total cals")]
        
        let bottomValues = ["Stroke dist: " + strokeDist + " m", "Drive length: \(String(format:"%.2f", drivelength)) m", "Stroke Count : " + String(bluetoothViewModel.connectedPerformanceMonitor!.strokeCount.value), "Recovery Time:  \(String(format:"%.2f", StrokeRecovery)) s", "Peak Force: " + String(Int(newtons)) + " N", "Speed:  \(String(format:"%.2f", CurrSpeed)) m/s", "Work:  \(String(format:"%.2f", workPerStroke)) J", "Drag: " + String(bluetoothViewModel.connectedPerformanceMonitor!.dragFactor.value)]
        
        let topColumns = [
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible())
        ]
        
        let bottomColumns = [
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible())
        ]
        VStack(spacing: 16) {
            // Switch between scenarios
            if(bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .FixedDistanceSplits || bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .FixedDistanceNoSplits) {
                // Scenario 1: One big rectangle showing distance remaining
                VStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.orange.opacity(0.3))
                            .frame(height: 70) // Big rectangle
                        
                        VStack {
                            Text("Distance: ")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                            Text(String( String(Int((bluetoothViewModel.connectedPerformanceMonitor!.workoutDuration.value * 100) - bluetoothViewModel.connectedPerformanceMonitor!.distance.value)) + " m")) // or distance remaining
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.bottom, 16)  // Padding for spacing
                    
                    LazyVGrid(columns: topColumns, spacing: 8) {
                                        ForEach(topValues, id: \.self) { value in
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(Color.blue.opacity(0.3))
                                                    .frame(height: 60)
                                                
                                                Text(value)
                                                    .font(.system(size: 22, weight: .bold))
                                                    .foregroundColor(.white)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.5)
                                            }
                                        }
                                    }
                    
                    // Bottom Grid (2x4)
                    LazyVGrid(columns: bottomColumns, spacing: 8) {
                        ForEach(bottomValues, id: \.self) { value in
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.green.opacity(0.3))
                                    .frame(height: 60)
                                
                                Text(value)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.5)
                            }
                        }
                    }
                }
            } else if (bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .FixedTimeSplits || bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .FixedTimeNoSplits) {
                // Scenario 2: One big rectangle showing time remaining
                VStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.orange.opacity(0.3))
                            .frame(height: 70) // Big rectangle
                        
                        VStack {
                            let secondsLeft: Double = ((bluetoothViewModel.connectedPerformanceMonitor!.workoutDuration.value) - bluetoothViewModel.connectedPerformanceMonitor!.elapsedTime.value)
                            
                            let minutes = Int(secondsLeft) / 60
                            let seconds = Int(secondsLeft) % 60
                            
                            Text("Time: ")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                            Text(String(String(format: "%d:%02d", minutes, seconds)))
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.bottom, 16)  // Padding for spacing
                    
                    LazyVGrid(columns: topColumns, spacing: 8) {
                                        ForEach(topValues, id: \.self) { value in
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(Color.blue.opacity(0.3))
                                                    .frame(height: 60)
                                                
                                                Text(value)
                                                    .font(.system(size: 22, weight: .bold))
                                                    .foregroundColor(.white)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.5)
                                            }
                                        }
                                    }
                    
                    // Bottom Grid (2x4)
                    LazyVGrid(columns: bottomColumns, spacing: 8) {
                        ForEach(bottomValues, id: \.self) { value in
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.green.opacity(0.3))
                                    .frame(height: 60)
                                
                                Text(value)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.5)
                            }
                        }
                    }
                }
            } else if (bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .JustRowSplits || bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .JustRowNoSplits) {
                // Scenario 3: Two rectangles showing distance rowed and time elapsed
                VStack {
                    HStack(spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.orange.opacity(0.3))
                                .frame(height: 70)
                            
                            
                            //                        Text("Elapsed Time : " + String(Int(bluetoothViewModel.connectedPerformanceMonitor!.elapsedTime.value)) + " Seconds")
                            //                        Text("Distance Rowed : " + String(Int(bluetoothViewModel.connectedPerformanceMonitor!.distance.value)) + " Meters")
                            VStack {
                                Text("Distance Rowed")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(String(String(Int(bluetoothViewModel.connectedPerformanceMonitor!.distance.value)) + " m"))
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.blue.opacity(0.3))
                                .frame(height: 70)
                            
                            VStack {
                                Text("Time Elapsed")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(String(String(Int(bluetoothViewModel.connectedPerformanceMonitor!.elapsedTime.value)) + " s"))
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .padding(.bottom, 16)  // Padding for spacing
                    
                    LazyVGrid(columns: topColumns, spacing: 8) {
                                        ForEach(topValues, id: \.self) { value in
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(Color.blue.opacity(0.3))
                                                    .frame(height: 60)
                                                
                                                Text(value)
                                                    .font(.system(size: 22, weight: .bold))
                                                    .foregroundColor(.white)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.5)
                                            }
                                        }
                                    }
                    
                    // Bottom Grid (2x4)
                    LazyVGrid(columns: bottomColumns, spacing: 8) {
                        ForEach(bottomValues, id: \.self) { value in
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.green.opacity(0.3))
                                    .frame(height: 60)
                                
                                Text(value)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.5)
                            }
                        }
                    }
                }
            }
            } .padding()
        }
    }

struct ConnectView: View {
    @ObservedObject var bluetoothViewModel: BluetoothViewModel
    @Environment(\.modelContext) private var modelContext
    @Query private var items: [Item]
        var body: some View {
            VStack {
                List {
                    Section(header: Text("My Row PAL")
                        .bold()
                        .font(.custom("AbrilFatface-Regular", size: 42))) {
                            // Additional UI content can go here.
                        }
                    
                    Button(action: {
                        bluetoothViewModel.toggleBluetooth()
                    }) {
                        Text(bluetoothViewModel.isBluetoothEnabled ? "Turn Off Bluetooth" : "Turn On Bluetooth")
                            .padding()
                    }
                    .frame(width: 320, height: 40)
                    .font(.title)
                    .foregroundColor(.white)
                    .background(.blue)
                    .cornerRadius(10)
                    
                    // Only show performance monitors when Bluetooth is enabled.
                    if bluetoothViewModel.isBluetoothEnabled {
                        
                        Section {
                            let identifiableMonitors = bluetoothViewModel.performanceMonitors
                            
                            ForEach(identifiableMonitors) { idmonitor in
                                Button(action: {
                                    print("Connecting to \(idmonitor.monitor.peripheralName)")
                                    bluetoothViewModel.connect(monitor: idmonitor.monitor)
                                    
                                }) {
                                    Text(idmonitor.monitor.peripheralName)
                                }
                            }
                            
                        }
                        
                        
                    }
                    
                }
                
                // Embed the SDK’s Bluetooth view controller for additional interactions if needed.
                BluetoothViewControllerRepresentable(isBluetoothEnabled: $bluetoothViewModel.isBluetoothEnabled)
                    .edgesIgnoringSafeArea(.all)
            }
        }
        #Preview {
            ContentView()
                .modelContainer(for: Item.self, inMemory: true)
        }
    }
//    var body: some View {
        
//        VStack {
//            List{
//                Section{
//                    let secondsLeftCurrentPace: Double = ((bluetoothViewModel.connectedPerformanceMonitor!.currentPace.value))
//
//                    let curminutes = Int(secondsLeftCurrentPace) / 60
//                    let curseconds = Int(secondsLeftCurrentPace) % 60
//                    
//                    let secondsLeftavg: Double = ((bluetoothViewModel.connectedPerformanceMonitor!.averagePace.value))
//
//                    let avgminutes = Int(secondsLeftavg) / 60
//                    let avgseconds = Int(secondsLeftavg) % 60
//                    let strokeDist = bluetoothViewModel.connectedPerformanceMonitor!.strokeDistance.value * 0.1
//                    let StrokeRecovery = bluetoothViewModel.connectedPerformanceMonitor!.strokeRecoveryTime.value
//                    let CurrSpeed = bluetoothViewModel.connectedPerformanceMonitor!.speed.value
//                    let newtons = bluetoothViewModel.connectedPerformanceMonitor!.peakDriveForce.value * 4.44822
//                    let totalCalories = Double(bluetoothViewModel.connectedPerformanceMonitor!.totalCalories.value) * 0.1
//                    let drivelength = bluetoothViewModel.connectedPerformanceMonitor!.driveLength.value
                    
//                    //Average pace in 500m , watts, and calories (also total burned)
//                    Text("Average pace in 500m , watts, and total calories burned")
//                    Text("Average Pace: " + String(format: "%d:%02d", avgminutes, avgseconds))
//                    Text("Average Force: " + String(bluetoothViewModel.connectedPerformanceMonitor!.averageDriveForce.value) + " W")
//                    Text("Total Calories Burned: \(totalCalories, specifier: "%.2f") calories")
//                    Text(" ")
//                    
//                    
//                    //Pace in 500m , watts, and calories
//                    Text("Pace in 500m , watts, and calories")
//                    Text("Current Pace: " + String(format: "%d:%02d", curminutes, curseconds))
//                    Text("Watts : " + String(bluetoothViewModel.connectedPerformanceMonitor!.strokePower.value) + " W")
//                    Text("Calories/hr : " + String(bluetoothViewModel.connectedPerformanceMonitor!.strokeCalories.value) + " Cal/hr")
//                    Text(" ")
//                    //Per Stroke Data (Distance, Count, Rate, Avg Rate, Recovery Time, Drive length per stroke, speed, peak force)
//                    Text("Per Stroke Data")
//                    Text("Stroke Distance: \(strokeDist, specifier: "%.2f") m")
//                    Text("Drive length: \(drivelength, specifier: "%.2f") m")
//                    Text("Stroke Count : " + String(bluetoothViewModel.connectedPerformanceMonitor!.strokeCount.value))
//                    Text("Stroke Rate: " + String(bluetoothViewModel.connectedPerformanceMonitor!.strokeRate.value) + " spm")
//                    Text("Stroke Recovery Time: \(StrokeRecovery, specifier: "%.2f") s")
//                    Text("Peak Drive Force (Instant Value) : " + String(Int(newtons)) + " N")
//                    Text("Speed: \(CurrSpeed, specifier: "%.2f") m/s")
//                    Text("Work : " + String(bluetoothViewModel.connectedPerformanceMonitor!.workPerStroke.value) + " J")
//                    Text("Drag Factor : " + String(bluetoothViewModel.connectedPerformanceMonitor!.dragFactor.value))
//                    
//                        }
//                Section{
//                    if(bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .FixedDistanceSplits || bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .FixedDistanceNoSplits){
//                        Text("Distance left: " + String(Int((bluetoothViewModel.connectedPerformanceMonitor!.workoutDuration.value * 100) - bluetoothViewModel.connectedPerformanceMonitor!.distance.value)))
//
//                    }
//                    else if (bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .FixedTimeSplits || bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .FixedTimeNoSplits){
//                        let secondsLeft: Double = ((bluetoothViewModel.connectedPerformanceMonitor!.workoutDuration.value) - bluetoothViewModel.connectedPerformanceMonitor!.elapsedTime.value)
//
//                        let minutes = Int(secondsLeft) / 60
//                        let seconds = Int(secondsLeft) % 60
//
//                        Text("Time left: " + String(format: "%d:%02d", minutes, seconds))
//                    }
//                    else if (bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .JustRowSplits || bluetoothViewModel.connectedPerformanceMonitor!.workoutType.value == .JustRowNoSplits){
//
//                        Text("Elapsed Time : " + String(Int(bluetoothViewModel.connectedPerformanceMonitor!.elapsedTime.value)) + " Seconds")
//                        Text("Distance Rowed : " + String(Int(bluetoothViewModel.connectedPerformanceMonitor!.distance.value)) + " Meters")
//                    }
//                }
//                    }
//            }
//    }
//}



 



