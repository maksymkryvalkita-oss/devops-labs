# Завдання 2: порахувати кількість слів у рядку
def count_words(text):
    return len(text.split())

if __name__ == "__main__":
    print(count_words("Git це система контролю версій"))  # 5
