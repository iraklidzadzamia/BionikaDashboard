-- ============================================
-- BIONIKA Admin Panel - Database Migration 001
-- Create Services Table with Prices
-- ============================================

-- Create services table
CREATE TABLE IF NOT EXISTS services (
  id SERIAL PRIMARY KEY,
  code VARCHAR(50) UNIQUE NOT NULL,
  name_ru TEXT NOT NULL,
  name_ka TEXT NOT NULL,
  name_en TEXT NOT NULL,
  price_gel INTEGER,
  price_range_min INTEGER,
  price_range_max INTEGER,
  duration_min INTEGER NOT NULL DEFAULT 30,
  calendar_type TEXT NOT NULL CHECK (calendar_type IN ('clinic', 'grooming')),
  description_ru TEXT,
  description_ka TEXT,
  description_en TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index for faster lookups
CREATE INDEX idx_services_code ON services(code);
CREATE INDEX idx_services_calendar_type ON services(calendar_type);
CREATE INDEX idx_services_is_active ON services(is_active);

-- Insert service data from workflow
INSERT INTO services (code, name_ru, name_ka, name_en, price_gel, duration_min, calendar_type, description_ru, description_ka, description_en) VALUES
('consultation', 'Консультация', 'კონსულტაცია', 'Consultation', 50, 30, 'clinic', 
  'Общая ветеринарная консультация', 'ზოგადი ვეტერინარული კონსულტაცია', 'General veterinary consultation'),
  
('consultation_chief', 'Консультация с главным врачом', 'კონსულტაცია მთავარ ექიმთან', 'Chief Vet Consultation', 80, 30, 'clinic',
  'Консультация у главного ветеринарного врача', 'კონსულტაცია მთავარ ვეტერინართან', 'Consultation with chief veterinarian'),

('vaccination_cat', 'Вакцинация кошки', 'ვაქცინაცია კატის', 'Cat Vaccination', 60, 30, 'clinic',
  'Комплексная вакцинация для кошек', 'კომპლექსური ვაქცინაცია კატებისთვის', 'Comprehensive cat vaccination'),

('vaccination_dog', 'Вакцинация собаки', 'ვაქცინაცია ძაღლის', 'Dog Vaccination', 55, 30, 'clinic',
  'Комплексная вакцинация для собак', 'კომპლექსური ვაქცინაცია ძაღლებისთვის', 'Comprehensive dog vaccination'),

('vaccination_rabies', 'Вакцинация от бешенства', 'ცოფის ვაქცინაცია', 'Rabies Vaccination', 30, 30, 'clinic',
  'Вакцинация против бешенства', 'ცოფის საწინააღმდეგო ვაქცინაცია', 'Rabies vaccination'),

('grooming', 'Груминг', 'გრუმინგი', 'Grooming', 80, 180, 'grooming',
  'Стрижка и уход за шерстью, от 80 GEL', 'თმის შეჭრა და მოვლა, 80 ლარიდან', 'Hair cutting and grooming, from 80 GEL'),

('microchip', 'Микрочип', 'მიკროჩიპი', 'Microchip', 50, 30, 'clinic',
  'Установка микрочипа для идентификации', 'მიკროჩიპის დადება იდენტიფიკაციისთვის', 'Microchip installation for identification'),

('vet_passport', 'Ветеринарный паспорт', 'ვეტერინარული პასპორტი', 'Veterinary Passport', 25, 30, 'clinic',
  'Оформление ветеринарного паспорта', 'ვეტერინარული პასპორტის გაფორმება', 'Veterinary passport issuance'),

('doc_travel', 'Документы для поездок', 'მოგზაურობის დოკუმენტები', 'Travel Documents', 100, 30, 'clinic',
  'Справка для поездок, затем обмен на лицензию в Минсельхозе', 'ცნობა მოგზაურობისთვის, შემდეგ გაცვლა ლიცენზიაზე', 'Health certificate for travel, then exchange for export license'),

('ultrasound_bladder', 'Эхоскопия мочевого пузыря', 'ექოსკოპია შარდის ბუშტი', 'Bladder Ultrasound', 50, 30, 'clinic',
  'УЗИ мочевого пузыря', 'შარდის ბუშტის ულტრაბგერითი გამოკვლევა', 'Urinary bladder ultrasound'),

('ultrasound_pregnancy', 'Эхоскопия беременности', 'ორსულობის ექოსკოპია', 'Pregnancy Ultrasound', 50, 30, 'clinic',
  'УЗИ для определения беременности', 'ულტრაბგერა ორსულობის დასადგენად', 'Pregnancy detection ultrasound'),

('lab_general', 'Общий анализ крови', 'სისხლის ზოგადი ანალიზი', 'General Blood Test', 30, 30, 'clinic',
  'Общий клинический анализ крови', 'სისხლის საერთო კლინიკური ანალიზი', 'Complete blood count'),

('lab_biochemistry', 'Биохимия крови', 'სისხლის ბიოქიმია', 'Blood Biochemistry', 150, 30, 'clinic',
  'Биохимический анализ крови', 'სისხლის ბიოქიმიური ანალიზი', 'Blood biochemistry analysis'),

('lab_electrolytes', 'Электролиты', 'ელექტროლიტები', 'Electrolytes', 70, 30, 'clinic',
  'Анализ электролитов крови', 'სისხლის ელექტროლიტების ანალიზი', 'Blood electrolytes analysis'),

('dentistry', 'Стоматология', 'სტომატოლოგია', 'Dentistry', 250, 60, 'clinic',
  'Стоматологические услуги, от 250 GEL', 'სტომატოლოგიური სერვისები, 250 ლარიდან', 'Dental services, from 250 GEL'),

('hospitalization', 'Госпитализация 24 часа', 'ჰოსპიტალიზაცია 24 საათი', 'Hospitalization 24h', 50, 30, 'clinic',
  'Госпитализация с круглосуточным наблюдением', 'ჰოსპიტალიზაცია მთელი დღე-ღამის მეთვალყურეობით', '24-hour hospitalization with monitoring'),

('surgery_cat_castration', 'Кастрация кота', 'კატის კასტრაცია', 'Male Cat Castration', 180, 120, 'clinic',
  'Хирургическая кастрация кота', 'კატის ქირურგიული კასტრაცია', 'Surgical castration of male cat'),

('surgery_cat_spay', 'Стерилизация кошки', 'კატის სტერილიზაცია', 'Female Cat Spay', 220, 150, 'clinic',
  'Хирургическая стерилизация кошки', 'კატის ქირურგიული სტერილიზაცია', 'Surgical spaying of female cat'),

('surgery_dog_castration', 'Кастрация собаки', 'ძაღლის კასტრაცია', 'Male Dog Castration', NULL, 135, 'clinic',
  'Хирургическая кастрация кобеля, от 180 GEL', 'ძაღლის ქირურგიული კასტრაცია, 180 ლარიდან', 'Surgical castration of male dog, from 180 GEL'),

('surgery_dog_spay', 'Стерилизация собаки', 'ძაღლის სტერილიზაცია', 'Female Dog Spay', NULL, 165, 'clinic',
  'Хирургическая стерилизация суки, от 240 GEL', 'ძაღლის ქირურგიული სტერილიზაცია, 240 ლარიდან', 'Surgical spaying of female dog, from 240 GEL')
ON CONFLICT (code) DO NOTHING;

-- Update price ranges for surgery services
UPDATE services SET price_range_min = 180, price_range_max = 180 WHERE code = 'surgery_dog_castration';
UPDATE services SET price_range_min = 240, price_range_max = 240 WHERE code = 'surgery_dog_spay';
UPDATE services SET price_range_min = 80, price_range_max = 150 WHERE code = 'grooming';
UPDATE services SET price_range_min = 250, price_range_max = 500 WHERE code = 'dentistry';

-- Add trigger to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_services_updated_at
    BEFORE UPDATE ON services
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Enable Row Level Security
ALTER TABLE services ENABLE ROW LEVEL SECURITY;

-- Allow public read access to services (prices are public info)
CREATE POLICY "Anyone can read services"
ON services FOR SELECT
TO anon, authenticated
USING (is_active = true);

-- Only authenticated users can modify services
CREATE POLICY "Authenticated users can modify services"
ON services FOR ALL
TO authenticated
USING (true)
WITH CHECK (true);

COMMENT ON TABLE services IS 'Veterinary clinic services with prices and durations';
COMMENT ON COLUMN services.calendar_type IS 'clinic or grooming - determines which Google Calendar to use';
COMMENT ON COLUMN services.duration_min IS 'Default duration in minutes for calendar booking';
