import {
  signInWithEmailAndPassword,
  signOut,
  updatePassword,
  EmailAuthProvider,
  reauthenticateWithCredential,
  onAuthStateChanged,
  type User,
} from "firebase/auth";
import { doc, getDoc } from "firebase/firestore";
import { auth, db } from "./firebase";
import type { AppUser } from "@/types";

export async function loginAdmin(email: string, password: string): Promise<AppUser> {
  if (!auth || !db) {
    throw new Error("Firebase is not configured. Please add your .env.local credentials.");
  }
  const cred = await signInWithEmailAndPassword(auth, email, password);
  const userDoc = await getDoc(doc(db, "users", cred.user.uid));

  if (!userDoc.exists()) {
    await signOut(auth);
    throw new Error(
      `User profile not found in Firestore at users/${cred.user.uid}`
    );
  }

  const profile = { id: userDoc.id, ...userDoc.data() } as AppUser;
  if (profile.role !== "admin") {
    await signOut(auth);
    throw new Error("Access denied. Administrator role is required.");
  }

  return profile;
}

export async function logoutAdmin(): Promise<void> {
  if (!auth) return;
  await signOut(auth);
}

export async function changeAdminPassword(
  currentPassword: string,
  newPassword: string
): Promise<void> {
  if (!auth?.currentUser || !auth.currentUser.email) {
    throw new Error("No authenticated admin user.");
  }
  const credential = EmailAuthProvider.credential(
    auth.currentUser.email,
    currentPassword
  );
  await reauthenticateWithCredential(auth.currentUser, credential);
  await updatePassword(auth.currentUser, newPassword);
}

export function subscribeAuthState(
  callback: (user: User | null) => void
): () => void {
  if (!auth) {
    callback(null);
    return () => {};
  }
  return onAuthStateChanged(auth, callback);
}
