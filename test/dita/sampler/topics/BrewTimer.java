public record BrewTimer(int seconds) {
    public boolean isDone(int elapsed) {
        return elapsed >= seconds;
    }
}
