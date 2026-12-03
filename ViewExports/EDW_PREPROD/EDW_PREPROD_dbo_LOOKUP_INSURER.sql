
CREATE VIEW dbo.LOOKUP_INSURER
AS 

    SELECT  be_id AS INSURER_BE ,
            insurer_name COLLATE Latin1_General_CI_AI AS [Insurer Name] ,
            insurer_code COLLATE Latin1_General_CI_AI AS [Insurer Code]
    FROM    AW_EDW.legacy.insurers WITH ( NOLOCK )
	WHERE insurer_code NOT IN ('awic','awslic','awnac','awsl')


