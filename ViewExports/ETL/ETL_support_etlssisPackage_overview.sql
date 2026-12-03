CREATE VIEW support.etlssisPackage_overview
AS
SELECT     admin.EtlSsisPackage.PackageName, admin.EtlSsisPackage.Active AS active_package, admin.EtlSsisPackageProcess.ProcessingGroup, 
                      admin.EtlSsisPackageProcess.ProcessingOrder, admin.EtlSsisPackageProcess.ProcessID, admin.EtlSsisPackageProcess.Active AS active_process, 
                      admin.EtlSsisProcess.ProcessName, admin.EtlSsisProcess.ProcessDesc, admin.EtlSsisProcess.ProcessLocation, 
                      admin.EtlSsisProcess.ProcessExecutable, admin.EtlSsisProcess.ProcessArguments, admin.EtlSsisProcess.Active AS active_processargument
FROM         admin.EtlSsisPackage INNER JOIN
                      admin.EtlSsisPackageProcess ON admin.EtlSsisPackage.PackageID = admin.EtlSsisPackageProcess.PackageID INNER JOIN
                      admin.EtlSsisProcess ON admin.EtlSsisPackageProcess.ProcessID = admin.EtlSsisProcess.ProcessID

