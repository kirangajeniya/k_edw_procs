

CREATE VIEW [Global].[process_log_report]
AS
SELECT server_alias, process_name,sqlcmd,error_description,database_name,date_added
FROM [Global].process_log WITH(NOLOCK)



