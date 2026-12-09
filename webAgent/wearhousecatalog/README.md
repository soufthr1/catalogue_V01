# Getting Started with Create React App

This project was bootstrapped with [Create React App](https://github.com/facebook/create-react-app).

## Admin management setup

The web app routes users with `users/{uid}.role == "ADMIN"` to the admin area. To bootstrap the first administrator, create or update that user's Firestore profile in the Firebase console and set `role` to `ADMIN`. Agent profiles should keep the `AGENT_DEPOT` role and their `distributorCode`. Create GMS accounts from the admin user screen with the `GMS` role; each GMS account can manage only its own franchises.

The admin area manages product records in `products`, distributor records in `distributors`, and creates Firebase Authentication users plus Firestore profiles through the `createManagedUser` callable function. GMS accounts create franchises in `franchises`; franchise images are optional and require Firebase Storage only when an image is uploaded. They can select products and set franchise-specific prices and stock status in each franchise's `products` subcollection. These overrides do not write to the shared product catalogue or distributor stock records.

On the PDA, choose either a distributor code or a GMS franchise during setup. The selected franchise can be changed from the catalogue screen. Franchise configuration and product overrides are read from Firestore; the PDA does not modify the shared product catalogue.

Install and deploy the callable function from the project directory:

```powershell
cd functions
npm install
cd ..
firebase deploy --only functions
```

The Firebase CLI project alias is set to `wearhousecatalog` in `.firebaserc`. The local Firestore rules preserve public catalog/status reads needed by the PDA, restrict depot stock writes to the assigned agent, reserve catalog/distributor/user writes for admins, and limit franchise writes to the owning GMS account. Review these rules before applying them; deploying them replaces the project's current Firestore rules:

```powershell
firebase deploy --only functions,firestore:rules
```

Deploy the callable function and rules before creating GMS accounts or using franchise setup on the PDA. A franchise can be created without an image and without setting up Storage. If you want to upload franchise or product images, first enable Firebase Storage in the Firebase console, then deploy its rules separately:

```powershell
firebase deploy --only storage
```

Cloud Functions deployment may require the Firebase project to use the Blaze billing plan. Storage requires Blaze billing.

## Available Scripts

In the project directory, you can run:

### `npm start`

Runs the app in the development mode.\
Open [http://localhost:3000](http://localhost:3000) to view it in your browser.

The page will reload when you make changes.\
You may also see any lint errors in the console.

### `npm test`

Launches the test runner in the interactive watch mode.\
See the section about [running tests](https://facebook.github.io/create-react-app/docs/running-tests) for more information.

### `npm run build`

Builds the app for production to the `build` folder.\
It correctly bundles React in production mode and optimizes the build for the best performance.

The build is minified and the filenames include the hashes.\
Your app is ready to be deployed!

See the section about [deployment](https://facebook.github.io/create-react-app/docs/deployment) for more information.

### `npm run eject`

**Note: this is a one-way operation. Once you `eject`, you can't go back!**

If you aren't satisfied with the build tool and configuration choices, you can `eject` at any time. This command will remove the single build dependency from your project.

Instead, it will copy all the configuration files and the transitive dependencies (webpack, Babel, ESLint, etc) right into your project so you have full control over them. All of the commands except `eject` will still work, but they will point to the copied scripts so you can tweak them. At this point you're on your own.

You don't have to ever use `eject`. The curated feature set is suitable for small and middle deployments, and you shouldn't feel obligated to use this feature. However we understand that this tool wouldn't be useful if you couldn't customize it when you are ready for it.

## Learn More

You can learn more in the [Create React App documentation](https://facebook.github.io/create-react-app/docs/getting-started).

To learn React, check out the [React documentation](https://reactjs.org/).

### Code Splitting

This section has moved here: [https://facebook.github.io/create-react-app/docs/code-splitting](https://facebook.github.io/create-react-app/docs/code-splitting)

### Analyzing the Bundle Size

This section has moved here: [https://facebook.github.io/create-react-app/docs/analyzing-the-bundle-size](https://facebook.github.io/create-react-app/docs/analyzing-the-bundle-size)

### Making a Progressive Web App

This section has moved here: [https://facebook.github.io/create-react-app/docs/making-a-progressive-web-app](https://facebook.github.io/create-react-app/docs/making-a-progressive-web-app)

### Advanced Configuration

This section has moved here: [https://facebook.github.io/create-react-app/docs/advanced-configuration](https://facebook.github.io/create-react-app/docs/advanced-configuration)

### Deployment

This section has moved here: [https://facebook.github.io/create-react-app/docs/deployment](https://facebook.github.io/create-react-app/docs/deployment)

### `npm run build` fails to minify

This section has moved here: [https://facebook.github.io/create-react-app/docs/troubleshooting#npm-run-build-fails-to-minify](https://facebook.github.io/create-react-app/docs/troubleshooting#npm-run-build-fails-to-minify)
