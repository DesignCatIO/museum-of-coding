class SessionTest {
    public static void main(String[] args) {
        Session session = new Session();
        var original = session.calculate("sin(30)");
        assert session.edit(7, 4, 2, "9").equals(new Session.Edit(4, 2, "9"));
        assert session.edit(6, 5, 0, "0").equals(new Session.Edit(5, 0, "0"));
        assert session.calculate("sin(90)").value() == 1;
        session.setAngle(Expression.Angle.RAD);
        assert session.recall(original).equals("sin(30)");
        assert session.angle() == Expression.Angle.DEG;
        assert session.edit(7, 7, 0, "+").equals(new Session.Edit(7, 0, "+"));
        assert session.calculate("Ans").value() == 1;

        session.calculate("1/3");
        assert session.edit(3, 3, 0, "*").equals(new Session.Edit(0, 3, "Ans*"));
        assert session.calculate("Ans*3").value() == 1;
        assert session.edit(5, 5, 0, "7").equals(new Session.Edit(0, 5, "7"));
        assert session.edit(1, 1, 0, "8").equals(new Session.Edit(1, 0, "8"));
        session.calculate("78");
        for (String bad : new String[] {"sqrt(-1)", "1/0", "exp(999)", "3+"}) {
            try {
                session.calculate(bad);
                throw new AssertionError("Accepted " + bad);
            } catch (IllegalArgumentException expected) {
                assert session.edit(bad.length(), bad.length(), 0, "2").start() == bad.length();
                assert session.calculate("Ans").value() == 78;
            }
        }
        try {
            session.edit(3, 1, 0, "1".repeat(Expression.MAX_LENGTH));
            throw new AssertionError("Accepted excess text");
        } catch (IllegalArgumentException expected) {
            assert session.edit(3, 0, 3, "").text().isEmpty();
            assert session.calculate("Ans+1").value() == 79;
        }
        System.out.println("Session tests passed");
    }
}
