-- Run on the MySQL server (172.17.0.1), database "radius"
INSERT INTO radcheck (username, attribute, op, value)
SELECT 'User2','Cleartext-Password',':=','radius'
WHERE NOT EXISTS (SELECT 1 FROM radcheck WHERE username='User2');
