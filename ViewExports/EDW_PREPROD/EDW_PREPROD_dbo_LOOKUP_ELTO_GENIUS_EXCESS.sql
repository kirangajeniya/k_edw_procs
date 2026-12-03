


CREATE VIEW [dbo].LOOKUP_ELTO_GENIUS_EXCESS
AS
    SELECT  maporf COLLATE Latin1_General_CI_AI PolicyNumber ,
            CASE WHEN sd.SFSFV1 = 'P' THEN 'Primary'
                 WHEN sd.SFSFV1 = 'E' THEN 'Excess'
                 ELSE sd.SFSFV1
            END AS PrimaryExcess ,
            SFC2CD LOB ,
            CORAAM Attachment ,
            COEAEA ExchangeRate ,
            COCTCO Coverage ,
            CORAAM * COEAEA AS Attachment_USD ,
            COD2OC AS AttachmentCurrency
    FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
            INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail sd ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
            INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON COMANU = SFMANU
                                                              AND comase = SFMASE
                                                              AND CORKRS = SFRKRS
            INNER JOIN ( SELECT CurrencyCode ,
                                exchangerate
                         FROM   EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                         WHERE  ExchangeRateDate = '*CURRENT'
                       ) fxtousd ON fxtousd.CurrencyCode = COD2OC COLLATE Latin1_General_CI_AI
            INNER JOIN ( SELECT CurrencyCode ,
                                exchangerate
                         FROM   EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                         WHERE  ExchangeRateDate = '*CURRENT'
                                AND isocode = 'gbp'
                       ) gbpfx ON gbpfx.CurrencyCode = 'GBP'
    WHERE   1 = 1
            AND SFSFV1 = 'e'					-- Excess
            AND COCTCO IN ( 'occ', 'agl' )	-- Occurrence OR Aggregate			
            AND CASE WHEN COD2OC <> 'GBP' -- GBP converted attachment amount less than 5m
                          THEN ( CORAAM * fxtousd.exchangerate )
                          / gbpfx.exchangerate
                     ELSE CORAAM
                END < 5000000
            AND SFC2CD = 'C1T'				-- UK EL




