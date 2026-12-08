
/*
SELECT 
	*
  FROM [ETL].[admin].[EtlSsisConfigurations] CONF
WHERE ConfigurationFilter LIKE '%procede%' AND ConfigurationFilter LIKE '%mail%'
AND ConfiguredValue LIKE '%Masha.Shtaveman@awacservices.com%'

--Vincent.Clappsy@awacservices.com,Masha.Shtaveman@awacservices.com,Sekhar.Mandava@awacservices.com,Max.Gluzman@awacservices.com,Laurie.Angelicchio@awac.com
*/

UPDATE CONF
	SET ConfiguredValue = 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com'
  FROM [ETL].[admin].[EtlSsisConfigurations] CONF
WHERE ConfigurationFilter LIKE '%procede%' AND ConfigurationFilter LIKE '%mail%'
AND ConfiguredValue LIKE '%Masha.Shtaveman@awacservices.com%'

--vsAlertBATProgBusinessUserEmailTo
--Masha.Shtaveman@awacservices.com,Laurie.Angelicchio@awac.com,jim.paulhus@awac.com,Kim.Venti@awac.com,Vadim.Shapiro@awac.com,heather.resto@awac.com,Subodh.Kulkarni@awacservices.com,Mauricio.Munilla@awacservices.com,Chris.Allabaugh@awacservices.com

--vsAlertBATProgSupportEmailTo
--Masha.Shtaveman@awacservices.com,Laurie.Angelicchio@awac.com,Kim.Venti@awac.com,Vadim.Shapiro@awac.com,Chris.Allabaugh@awacservices.com,Subodh.Kulkarni@awacservices.com,Mauricio.Munilla@awacservices.com

--vsAlertCashMessageEmailTo
--EDW_PRCDCSHUSR@awac.com