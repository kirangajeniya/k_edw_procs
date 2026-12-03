
CREATE VIEW [dbo].[LOOKUP_RENEWAL_BUSINESS]
AS
    SELECT  be_id AS RENEW_BUS_BE ,
            business_renewal_name COLLATE Latin1_General_CI_AI AS [Renewal Business Name] ,
            business_renewal_code COLLATE Latin1_General_CI_AI AS [Renewal Business Code]
    FROM    AW_EDW.legacy.business_renewals WITH ( NOLOCK )


