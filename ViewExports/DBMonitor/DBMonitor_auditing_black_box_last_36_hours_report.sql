CREATE VIEW auditing.black_box_last_24_hours_report
AS
SELECT     TextData, NTUserName, NTDomainName, HostName, ApplicationName, LoginName, StartTime, Severity, ServerName, EventClass, ObjectName, 
                      DatabaseName, SessionLoginName
FROM         auditing.black_box_details WITH (nolock)
WHERE     (StartTime >= DATEADD(hh, - 36, GETDATE()))

