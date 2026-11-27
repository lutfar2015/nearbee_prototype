export type SocialPlatform = 'instagram' | 'tiktok' | 'facebook' | 'x';

export interface ProfileInput {
  username: string;
  fullName: string;
  dateOfBirth: string;
  gender?: string;
  showGender: boolean;
  occupation?: string;
  bio: string;
  interests: string[];
  socialLinks: Partial<Record<SocialPlatform, string>>;
}

export interface UserProfile extends ProfileInput {
  userId: string;
  avatarUrl: string | null;
  avatarBlurhash: string | null;
  coverUrl: string | null;
}
