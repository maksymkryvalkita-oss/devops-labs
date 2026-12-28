# Завдання 1: обчислити суму парних чисел від 1 до N
def sum_even(n):
    return sum(range(2, n + 1, 2))

if __name__ == "__main__":
    print(sum_even(10))  # 30
