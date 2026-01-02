export interface User {
    id?: number;
    name: string;
    role: 'BUYER' | 'PHOTOGRAPHER';
}

export interface Photo {
    id?: number;
    title: string;
    price: number;
    preview_url: string;
    original_url: string;
    photographer_id: number;
    created_at?: Date;
}

export interface Order {
    id?: number;
    user_id: number;
    photo_id: number;
    status: 'PAID';
    created_at?: Date;
}
