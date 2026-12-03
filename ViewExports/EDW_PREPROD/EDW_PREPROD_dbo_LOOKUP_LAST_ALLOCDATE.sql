
CREATE VIEW dbo.LOOKUP_LAST_ALLOCDATE
AS
    SELECT  audit_number COLLATE Latin1_General_CI_AI AS AuditNumber, last_allocation_date AS LastAllocationDate
    
    FROM    AW_EDW.legacy.last_allocation_dates WITH ( NOLOCK )
