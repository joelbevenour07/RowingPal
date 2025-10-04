# RowingPal

An application to wirelessly pair with Concept 2 Rowing Machine PM5 screens via CoreBluetooth. User should be able to see live data about their current workout.


### Prerequisites

macOS with Xcode 15+ installed
An Apple Developer account
An iPhone device

### Installing

A step-by-step series of examples that tell you how to get a development environment running.

1. Clone the repository:
```In the Applications folder in Finder, create a new folder and navigate to it in the terminal. Then use git clone https://github.com/joelbevenour07/RowingPal```

2. View in Xcode
``` Either manually open the project directory in XCode or run open RowingPal_Project.xcodeproj. Make sure in Signing and Capability options under the project options, your own personal team (Developer Account) is assigned.```

4. Ensure Package Dependencies are added
   ``` This application uses the Concept2 SDK package dependency. It should automatically add this dependency. If not, go to File -> Add Package Dependency -> Choose concept2-sdk ```

5. Enable trust for Developer App
   ``` Plug in the iPhone to the Mac Device, then select it as the Run Destination in Xcode. Before running, on your iPhone, navigate to settings -> general -> VPN & Device Settings and trust the developer (Your Developer Accout) to ensure the app can build locally on your iPhone. ```
   

## Built With

- [Concept2 SDK]([http://flask.pocoo.org/](https://github.com/BoutFitness/Concept2-SDK)) - SDK used to streamline PM5 Data transfer
- [SwiftUI]([https://www.sqlalchemy.org/](https://developer.apple.com/swiftui/)) - User interface
- [CoreBluetooth]((https://developer.apple.com/documentation/corebluetooth)) - Bluetooth connection framework


## Authors

- **Joel Bevenour** - App Development
- **Dr. Thomas Blum** - Advisor
