-- Учёт успеваемости. PostgreSQL. Выполнить один раз в пустой базе.
BEGIN;

CREATE TABLE study_groups (
    group_id integer PRIMARY KEY,
    name varchar(20) NOT NULL UNIQUE CHECK (trim(name) <> ''),
    admission_date date NOT NULL CHECK (admission_date <= CURRENT_DATE)
);

CREATE TABLE students (
    student_id integer PRIMARY KEY,
    full_name varchar(120) NOT NULL CHECK (trim(full_name) <> ''),
    birth_date date NOT NULL CHECK (birth_date < CURRENT_DATE),
    email varchar(100) NOT NULL UNIQUE CHECK (email ~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$'),
    group_id integer NOT NULL REFERENCES study_groups,
    UNIQUE (student_id, group_id)
);

CREATE TABLE teachers (
    teacher_id integer PRIMARY KEY,
    full_name varchar(120) NOT NULL CHECK (trim(full_name) <> ''),
    birth_date date NOT NULL CHECK (birth_date < CURRENT_DATE),
    email varchar(100) NOT NULL UNIQUE CHECK (email ~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$')
);

CREATE TABLE subjects (
    subject_id integer PRIMARY KEY,
    name varchar(100) NOT NULL UNIQUE CHECK (trim(name) <> ''),
    category varchar(25) NOT NULL CHECK (category IN
        ('математическое', 'гуманитарное', 'профильное'))
);

CREATE TABLE courses (
    course_id integer PRIMARY KEY,
    group_id integer NOT NULL REFERENCES study_groups,
    subject_id integer NOT NULL REFERENCES subjects ON DELETE RESTRICT,
    teacher_id integer NOT NULL REFERENCES teachers,
    start_date date NOT NULL,
    end_date date NOT NULL CHECK (end_date >= start_date),
    UNIQUE (group_id, subject_id, start_date),
    UNIQUE (course_id, group_id)
);

CREATE TABLE grades (
    student_id integer NOT NULL,
    course_id integer NOT NULL,
    group_id integer NOT NULL,
    grade_date date NOT NULL CHECK (grade_date <= CURRENT_DATE),
    assessment_type varchar(12) NOT NULL CHECK (assessment_type IN ('экзамен', 'работа')),
    grade smallint NOT NULL CHECK (grade BETWEEN 1 AND 5),
    PRIMARY KEY (student_id, course_id, grade_date, assessment_type),
    FOREIGN KEY (student_id, group_id)
        REFERENCES students (student_id, group_id),
    FOREIGN KEY (course_id, group_id)
        REFERENCES courses (course_id, group_id)
);

INSERT INTO study_groups VALUES
    (1, 'ЛТ-21', make_date(EXTRACT(YEAR FROM CURRENT_DATE - INTERVAL '8 months')::int - 1, 9, 1)),
    (2, 'ЛТ-11', make_date(EXTRACT(YEAR FROM CURRENT_DATE - INTERVAL '8 months')::int, 9, 1));

INSERT INTO students VALUES
    (1, 'Пыхтеев Владислав Сергеевич', '2002-03-27', 'student1@hse.ru', 1),
    (2, 'Андрианова Ирина Владимировна', '2002-10-07', 'student2@hse.ru', 1),
    (3, 'Бахтина Виктория Михайловна', '2002-07-29', 'student3@hse.ru', 1),
    (4, 'Кабанова Екатерина Алексеевна', '2001-04-28', 'student4@hse.ru', 1),
    (5, 'Рублевская Анастасия Александровна', '2001-06-05', 'student5@hse.ru', 1),
    (6, 'Гусякова Ольга Николаевна', '2000-08-31', 'student6@hse.ru', 2),
    (7, 'Дерябина Татьяна Анатольевна', '2001-05-13', 'student7@hse.ru', 2),
    (8, 'Евсеев Кирилл Николаевич', '2002-12-03', 'student8@hse.ru', 2),
    (9, 'Ковтуняк Иван Иванович', '2000-09-25', 'student9@hse.ru', 2),
    (11, 'Мартынов Никита Игоревич', '2002-07-02', 'student11@hse.ru', 1),
    (12, 'Соколова Дарья Павловна', '2001-09-26', 'student12@hse.ru', 2);

INSERT INTO teachers VALUES
    (1, 'Калугин-Балашов Дмитрий', '1979-03-12', 'teacher1@hse.ru'),
    (2, 'Козлова Анна', '1979-12-25', 'teacher2@hse.ru'),
    (3, 'Буряк Тимофей Валерьевич', '1980-08-14', 'teacher3@hse.ru'),
    (4, 'Мустакерски Александр Сашев', '1980-10-16', 'teacher4@hse.ru');

INSERT INTO subjects VALUES
    (1, 'Базы данных', 'профильное'),
    (2, 'Ключевые технологии в LegalTech', 'профильное'),
    (3, 'Моделирование и анализ бизнес-процессов', 'профильное'),
    (4, 'Наука о данных для юристов (Python)', 'профильное'),
    (5, 'Математическая статистика', 'математическое'),
    (6, 'История права', 'гуманитарное'),
    (7, 'Основы делопроизводства', 'профильное');

-- Для примера каждый курс длится с 1 сентября по 31 августа.
INSERT INTO courses
SELECT c.id, c.group_name, c.subject, c.teacher,
       (g.admission_date + (c.study_year - 1) * INTERVAL '1 year')::date,
       (g.admission_date + c.study_year * INTERVAL '1 year')::date - 1
FROM (VALUES
    (1, 1, 1, 1, 1),
    (2, 1, 2, 2, 2),
    (3, 1, 3, 3, 1),
    (4, 1, 4, 4, 2),
    (5, 1, 5, 4, 1),
    (6, 1, 6, 2, 1),
    (7, 2, 1, 4, 1),
    (8, 2, 3, 4, 1),
    (9, 2, 5, 4, 1),
    (10, 2, 6, 2, 1)
) AS c(id, group_name, subject, teacher, study_year)
JOIN study_groups g ON g.group_id = c.group_name;

-- Для текущего семестра ноль означает оценку в день запуска.
INSERT INTO grades
SELECT r.student, r.course, c.group_id,
       CASE WHEN r.days = 0 THEN CURRENT_DATE
            ELSE LEAST(c.start_date + r.days, CURRENT_DATE) END,
       r.assessment_type, r.grade
FROM (VALUES
    (1, 1, 107, 'экзамен', 5),
    (2, 1, 99, 'экзамен', 5),
    (3, 1, 106, 'экзамен', 4),
    (4, 1, 92, 'экзамен', 4),
    (5, 1, 92, 'экзамен', 3),
    (11, 1, 94, 'экзамен', 4),
    (1, 2, 106, 'экзамен', 5),
    (2, 2, 101, 'экзамен', 5),
    (3, 2, 98, 'экзамен', 4),
    (4, 2, 102, 'экзамен', 3),
    (5, 2, 97, 'экзамен', 4),
    (11, 2, 92, 'экзамен', 3),
    (1, 3, 85, 'работа', 5),
    (2, 3, 73, 'работа', 4),
    (3, 3, 54, 'работа', 3),
    (4, 3, 36, 'работа', 4),
    (5, 3, 38, 'работа', 5),
    (11, 3, 56, 'работа', 4),
    (1, 4, 97, 'экзамен', 5),
    (2, 4, 104, 'экзамен', 4),
    (3, 4, 94, 'экзамен', 3),
    (4, 4, 93, 'экзамен', 4),
    (5, 4, 106, 'экзамен', 5),
    (11, 4, 101, 'экзамен', 4),
    (1, 5, 82, 'работа', 5),
    (2, 5, 58, 'работа', 5),
    (3, 5, 83, 'работа', 4),
    (4, 5, 40, 'работа', 3),
    (5, 5, 77, 'работа', 2),
    (11, 5, 34, 'работа', 4),
    (1, 6, 88, 'работа', 2),
    (2, 6, 79, 'работа', 5),
    (3, 6, 85, 'работа', 4),
    (4, 6, 40, 'работа', 4),
    (5, 6, 52, 'работа', 3),
    (11, 6, 61, 'работа', 4),
    (6, 7, 0, 'экзамен', 2),
    (7, 7, 101, 'экзамен', 4),
    (8, 7, 98, 'экзамен', 3),
    (9, 7, 0, 'экзамен', 2),
    (12, 7, 108, 'экзамен', 4),
    (6, 8, 60, 'работа', 4),
    (7, 8, 53, 'работа', 5),
    (8, 8, 75, 'работа', 4),
    (9, 8, 43, 'работа', 4),
    (12, 8, 71, 'работа', 5),
    (6, 9, 43, 'работа', 3),
    (7, 9, 59, 'работа', 4),
    (8, 9, 0, 'работа', 2),
    (9, 9, 58, 'работа', 5),
    (12, 9, 49, 'работа', 4),
    (6, 10, 38, 'работа', 4),
    (7, 10, 63, 'работа', 4),
    (8, 10, 83, 'работа', 4),
    (9, 10, 0, 'работа', 2),
    (12, 10, 41, 'работа', 3)
) AS r(student, course, days, assessment_type, grade)
JOIN courses c ON c.course_id = r.course;

-- 1. Студенты по предмету
SELECT DISTINCT s.full_name, g.name AS group_name,
       g.admission_date
FROM students s
JOIN study_groups g USING (group_id)
JOIN courses c USING (group_id)
JOIN subjects p USING (subject_id)
WHERE p.name = 'Базы данных'
ORDER BY group_name, s.full_name;

-- 2. Предметы преподавателя
SELECT DISTINCT p.name
FROM courses c
JOIN subjects p USING (subject_id)
WHERE c.teacher_id = 1
ORDER BY p.name;

-- 3. Средний балл студента
SELECT s.full_name, ROUND(AVG(r.grade), 2) AS avg_grade
FROM students s
JOIN grades r USING (student_id)
WHERE s.student_id = 1
GROUP BY s.student_id, s.full_name;

-- 4. Рейтинг преподавателей
SELECT p.full_name, ROUND(AVG(r.grade), 2) AS avg_grade
FROM teachers p
JOIN courses c USING (teacher_id)
JOIN grades r USING (course_id)
GROUP BY p.teacher_id, p.full_name
ORDER BY AVG(r.grade) DESC, p.full_name;

-- 5. Более трёх предметов за последний год
SELECT p.full_name,
       COUNT(DISTINCT c.subject_id) AS subject_count
FROM teachers p
JOIN courses c USING (teacher_id)
WHERE c.start_date <= CURRENT_DATE
  AND c.end_date >= CURRENT_DATE - INTERVAL '1 year'
GROUP BY p.teacher_id, p.full_name
HAVING COUNT(DISTINCT c.subject_id) > 3;

-- 6. Сравнение двух направлений
WITH averages AS (
    SELECT s.full_name,
        AVG(r.grade) FILTER (WHERE p.category =
            'математическое') AS math_avg,
        AVG(r.grade) FILTER (WHERE p.category =
            'гуманитарное') AS humanities_avg
    FROM students s
    JOIN grades r USING (student_id)
    JOIN courses c USING (course_id)
    JOIN subjects p USING (subject_id)
    GROUP BY s.student_id, s.full_name
)
SELECT full_name, ROUND(math_avg, 2) AS mathematics,
       ROUND(humanities_avg, 2) AS humanities
FROM averages
WHERE math_avg > 4 AND humanities_avg < 3;

-- 7. Двойки за текущий семестр
WITH low_grades AS (
    SELECT p.name, COUNT(*) AS total
    FROM grades r
    JOIN courses c USING (course_id)
    JOIN subjects p USING (subject_id)
    WHERE r.grade = 2 AND r.grade_date >=
        date_trunc('year', CURRENT_DATE) +
        CASE
          WHEN EXTRACT(MONTH FROM CURRENT_DATE) >= 9
            THEN INTERVAL '8 months'
          WHEN EXTRACT(MONTH FROM CURRENT_DATE) >= 2
            THEN INTERVAL '1 month'
          ELSE INTERVAL '-4 months'
        END
    GROUP BY p.name
)
SELECT * FROM low_grades
WHERE total = (SELECT MAX(total) FROM low_grades);

-- 8. Отличные оценки на всех экзаменах
SELECT DISTINCT s.full_name AS student, d.name,
       p.full_name AS teacher
FROM grades r
JOIN students s USING (student_id)
JOIN courses c USING (course_id)
JOIN subjects d USING (subject_id)
JOIN teachers p USING (teacher_id)
WHERE r.assessment_type = 'экзамен'
  AND r.student_id IN (
    SELECT student_id
    FROM grades
    WHERE assessment_type = 'экзамен'
    GROUP BY student_id
    HAVING MIN(grade) = 5
  )
ORDER BY student, d.name;

-- 9. Средний балл по годам магистратуры
SELECT EXTRACT(YEAR FROM AGE(r.grade_date,
       g.admission_date))::int + 1 AS year_of_study,
       ROUND(AVG(r.grade), 2) AS avg_grade
FROM grades r
JOIN study_groups g USING (group_id)
WHERE r.student_id = 1
  AND r.grade_date >= g.admission_date
GROUP BY year_of_study
ORDER BY year_of_study;

-- 10. Сравнение групп по предметам
WITH results AS (
    SELECT subject_id, r.group_id,
           AVG(grade) AS mean_grade
    FROM grades r
    JOIN courses c USING (course_id)
    JOIN study_groups g ON g.group_id = r.group_id
    WHERE r.grade_date <
          g.admission_date + INTERVAL '1 year'
    GROUP BY subject_id, r.group_id
)
SELECT p.name, g.name AS group_name,
       ROUND(a.mean_grade, 2) AS grade
FROM results a
JOIN study_groups g USING (group_id)
JOIN subjects p USING (subject_id)
WHERE a.mean_grade > (
    SELECT MAX(b.mean_grade) FROM results b
    WHERE b.subject_id = a.subject_id
      AND b.group_id <> a.group_id
)
ORDER BY p.name;

-- 11. Добавление студента
INSERT INTO students
    (student_id, full_name, birth_date, email, group_id)
VALUES (10, 'Макарова Марина Владимировна',
        '2000-07-14', 'student10@hse.ru', 2)
RETURNING *;

-- 12. Обновление почты преподавателя
UPDATE teachers
SET email = 'a.kozlova@hse.ru'
WHERE teacher_id = 2
RETURNING teacher_id, full_name, email;

-- 13. Удаление предмета
-- Сначала сравниваем предмет с оценками и предмет без курсов.
SELECT p.name, COUNT(DISTINCT c.course_id) AS courses,
       COUNT(r.grade) AS grades
FROM subjects p
LEFT JOIN courses c USING (subject_id)
LEFT JOIN grades r USING (course_id)
WHERE p.subject_id IN (1, 7)
GROUP BY p.subject_id, p.name
ORDER BY p.subject_id;

DELETE FROM subjects p
WHERE p.subject_id = 7
  AND NOT EXISTS (
    SELECT 1 FROM courses c
    WHERE c.subject_id = p.subject_id
  )
RETURNING p.subject_id, p.name;

-- 14. Выставление оценки
INSERT INTO grades
    (student_id, course_id, group_id,
     grade_date, assessment_type, grade)
SELECT s.student_id, c.course_id, s.group_id,
       CURRENT_DATE, 'работа', 5
FROM students s
JOIN courses c USING (group_id)
WHERE s.student_id = 10
  AND c.subject_id = 1
  AND c.teacher_id = 4
  AND c.start_date <= CURRENT_DATE
ORDER BY c.start_date DESC
LIMIT 1
RETURNING *;

COMMIT;
