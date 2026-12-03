


CREATE VIEW [dbo].MAP_TRX_BRCH_EDW
AS
    SELECT  BE_ID ,
            START_DATE ,
            END_DATE ,
            TXN_BRCH ,
            TXN_BRCH_NAME ,
            TXN_BRCH_CD
    FROM    EDW_PREPROD.dbo.MAP_TRX_BRCH
    WHERE   END_DATE = '12/31/9999'
            AND TXN_BRCH_CD NOT IN ( 'NEWYORKN', 'CHICAGOA', 'CHICAGON',
                                     'NEWYORKA', 'SANFRANA', 'BOSTONA',
                                     'BOSTONN', 'SANFRANN', 'FARMINGT',
                                     'SOUTHERN', 'singRSA', 'hngkRSA',
                                     'LOS ANGE', 'USCLEAR' )
    






