CREATE VIEW LOOKUP_UA
AS
    SELECT  be_id AS UA_BE ,
            underwriting_assistant_full_name AS [UA Name] ,
            underwriting_assistant_code AS [UA Code]
    FROM    legacy.underwriting_assistants

