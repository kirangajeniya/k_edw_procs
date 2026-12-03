CREATE VIEW LOOKUP_UW
AS
    SELECT  be_id AS UW_BE ,
            underwriter_full_name AS [Underwriter Name] ,
            underwriter_code AS [Underwriter Code]
    FROM    legacy.underwriters

