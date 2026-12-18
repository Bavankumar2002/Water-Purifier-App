"use client";

import { useEffect, useState } from "react";
import { subscribeToCollection } from "@/lib/firestore";

export function useFirestoreCollection<T>(
  collectionName: string,
  orderByField = "createdAt"
) {
  const [data, setData] = useState<T[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<Error | null>(null);

  useEffect(() => {
    setLoading(true);
    const unsub = subscribeToCollection<T>(
      collectionName,
      (items) => {
        setData(items);
        setLoading(false);
        setError(null);
      },
      (err) => {
        setError(err);
        setLoading(false);
      },
      orderByField
    );

    return () => unsub();
  }, [collectionName, orderByField]);

  return { data, loading, error };
}
