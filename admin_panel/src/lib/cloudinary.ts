export async function uploadImageToCloudinary(file: File): Promise<string> {
  const formData = new FormData();
  formData.append("file", file);

  const res = await fetch("/api/cloudinary/upload", {
    method: "POST",
    body: formData,
  });

  if (res.ok) {
    const data = (await res.json()) as { secure_url: string };
    return data.secure_url;
  }

  // Fallback to unsigned client upload if server route is not configured
  const cloudName =
    process.env.NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME || "r3f5kqvi";
  const uploadPreset =
    process.env.NEXT_PUBLIC_CLOUDINARY_UPLOAD_PRESET || "aquapure_unsigned";
  if (!cloudName || !uploadPreset) {
    const err = await res.text();
    throw new Error(err || "Cloudinary upload failed.");
  }

  const unsignedForm = new FormData();
  unsignedForm.append("file", file);
  unsignedForm.append("upload_preset", uploadPreset);
  unsignedForm.append("folder", "water_purifier_products");

  const directRes = await fetch(
    `https://api.cloudinary.com/v1_1/${cloudName}/image/upload`,
    {
      method: "POST",
      body: unsignedForm,
    }
  );

  if (!directRes.ok) {
    const errText = await directRes.text();
    throw new Error(`Cloudinary upload failed: ${errText}`);
  }

  const data = (await directRes.json()) as { secure_url: string };
  return data.secure_url;
}
