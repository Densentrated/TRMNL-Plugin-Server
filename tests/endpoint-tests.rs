#[cfg(test)]
mod tests {
    #[test]
    fn test_always_passes() {
        // Simple test that always passes to verify test setup
        assert_eq!(2 + 2, 4);
        assert!(true);
        println!("Test is working correctly!");
    }

    #[test]
    fn test_basic_math() {
        let result = 10 * 5;
        assert_eq!(result, 50);
    }

    #[test]
    fn test_string_operations() {
        let greeting = "Hello, World!";
        assert!(!greeting.is_empty());
        assert!(greeting.contains("World"));
    }
}
