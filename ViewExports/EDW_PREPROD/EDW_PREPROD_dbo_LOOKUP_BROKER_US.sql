CREATE VIEW [dbo].[LOOKUP_BROKER_US]
AS
    SELECT  CompanyCode ,
            CASE ZNNU.NUNUCD
              WHEN 'ABK' THEN 'AWAU'
              ELSE 'NUIC'
            END AS IssuingCompanyCode ,
            CompanyName ,
            LegalName ,
            DomicileRegion ,
            DomicileCountry ,
            DomicileState ,
            Address ,
            PostalCode ,
            DunnandBradstreetNumber ,
            PhoneNumber ,
            FaxNumber ,
            EmailAddress ,
            AddressLine1 ,
            AddressLine2 ,
            AddressLine3 ,
            AddressLine4 ,
            AddressLine5 ,
            SL_License_No AS FEIN ,
            SLA_Number AS License
    FROM    SRC_GENIUS_DB.dbo.ZNNUDF00_NameUsage ZNNU WITH ( NOLOCK )
            INNER JOIN EDW_Staging.dbo.tmp_Company8 WITH ( NOLOCK ) ON ZNNU.NUNACD = EDW_Staging.dbo.tmp_Company8.CompanyCode
    WHERE   ( ZNNU.NUNUCD = 'ABK' )
            OR ( ZNNU.NUNUCD = 'NBK' )

