
CREATE VIEW dbo.VW_MDM_UNDERWRITER
AS 

select  
[Name] COLLATE Latin1_General_CI_AI as UNDERWRITER_FULL_NAME,
[Forename] COLLATE Latin1_General_CI_AI as UNDERWRITER_FORENAME,
[Surname] COLLATE Latin1_General_CI_AI as UNDERWRITER_SURNAME,
[Surname] + ', ' + [Forename] COLLATE Latin1_General_CI_AI as UNDERWRITER_SURNAME_FORENAME,
[Office_Name] as OFFICE,
[Date of Departure] as DATE_OF_DEPARTURE
from 
mds.mdm.UNDERWRITER 
where 
ValidationStatus='Validation Succeeded'
