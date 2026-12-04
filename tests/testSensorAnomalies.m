function tests = testSensorAnomalies
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
addpath(fullfile(root,'src','anomaly'), fullfile(root,'src','preprocessing'), fullfile(root,'src','inference'));
testCase.addTeardown(@() path(originalPath));
testCase.TestData.root = root;
testCase.TestData.names = engineSchema;
testCase.TestData.modelPath = fullfile(root,'data','processed','final_engine_model.mat');
end

function testReferenceOrderStatisticsAndTrainingOnly(testCase)
d = testCase.TestData;
folder = matlab.unittest.fixtures.TemporaryFolderFixture; testCase.applyFixture(folder);
trainPath = fullfile(d.root,'data','raw','train.csv');
artifact = fullfile(folder.Folder,'reference.mat');
r = buildSensorReferenceRanges(trainPath, artifact);
original = readtable(trainPath);
X = original{:, d.names};
verifyEqual(testCase, r.featureNames, d.names);
verifyEqual(testCase, r.trainingRowCount, 15628);
verifyEqual(testCase, r.lowerBoundary, prctile(X,5,1));
verifyEqual(testCase, r.upperBoundary, prctile(X,95,1));
verifyEqual(testCase, r.statistics.minimum, min(X,[],1));
verifyEqual(testCase, r.statistics.maximum, max(X,[],1));
verifyEqual(testCase, r.statistics.mean, mean(X,1));
verifyEqual(testCase, r.statistics.standardDeviation, std(X,0,1));
verifyEqual(testCase, r.statistics.median, median(X,1));
verifyEqual(testCase, r.sourceDataset, 'Publisher training split: data/raw/train.csv');
verifyEqual(testCase, numel(r.sourceTrainingCsvSha256), 64);
end

function testBoundaryEqualityAndSingleOutliers(testCase)
r = fixtureReference();
atBounds = analyzeSensorAnomalies(r.lowerBoundary, r);
verifyEqual(testCase, {atBounds.parameters.statisticalStatus}, repmat({'WITHIN_RANGE'},1,6));
atBounds = analyzeSensorAnomalies(r.upperBoundary, r);
verifyEqual(testCase, {atBounds.parameters.statisticalStatus}, repmat({'WITHIN_RANGE'},1,6));
x = mean([r.lowerBoundary;r.upperBoundary],1); x(1) = r.lowerBoundary(1)-1;
result = analyzeSensorAnomalies(x,r);
verifyEqual(testCase, result.parameters(1).statisticalStatus, 'LOW');
verifyEqual(testCase, result.parameters(1).distanceOutsideReferenceRange, 1);
verifyEqual(testCase, result.totalAnomalies, 1);
x = mean([r.lowerBoundary;r.upperBoundary],1); x(2) = r.upperBoundary(2)+2;
result = analyzeSensorAnomalies(x,r);
verifyEqual(testCase, result.parameters(2).statisticalStatus, 'HIGH');
verifyEqual(testCase, result.parameters(2).distanceOutsideReferenceRange, 2);
end

function testWithinMultipleNamesAndInspectionAreas(testCase)
r = fixtureReference(); x = mean([r.lowerBoundary;r.upperBoundary],1);
result = analyzeSensorAnomalies(x,r);
verifyEqual(testCase, result.totalAnomalies, 0);
verifyEqual(testCase, result.explanations{1}, 'No individual sensor readings are outside the configured statistical reference ranges.');
x(1) = r.lowerBoundary(1)-1; x(2) = r.upperBoundary(2)+1; x(5) = r.lowerBoundary(5)-1; x(6) = r.upperBoundary(6)+1;
result = analyzeSensorAnomalies(x,r);
verifyEqual(testCase, result.totalAnomalies, 4);
verifyEqual(testCase, {result.parameters.suggestedInspectionArea}, ...
    {'engine speed control','lubrication system','','','lubrication and cooling systems','cooling system'});
verifyTrue(testCase, contains(result.explanations{1}, 'Engine speed is below'));
verifyTrue(testCase, contains(result.explanations{2}, 'Lubricating oil pressure is above'));
verifyTrue(testCase, contains(result.explanations{3}, 'Lubricating oil temperature is below'));
verifyTrue(testCase, all(contains(result.explanations, 'statistical anomaly, not a verified mechanical fault')));
end

function testInvalidInputsAndReferenceOrder(testCase)
r = fixtureReference();
invalidShapeOrType = {zeros(1,5), zeros(6,1), '123456', {1,2,3,4,5,6}, zeros(2,6), ...
    [1 2 3 4 5 6+1i]};
for k = 1:numel(invalidShapeOrType)
    verifyError(testCase, @() analyzeSensorAnomalies(invalidShapeOrType{k},r), 'SensorAnomaly:ReadingShape');
end
invalidNumericValues = {[1 2 3 4 5 NaN], [1 2 3 4 5 Inf]};
for k = 1:numel(invalidNumericValues)
    verifyError(testCase, @() analyzeSensorAnomalies(invalidNumericValues{k},r), 'SensorAnomaly:SensorValue');
end
badRef = r; badRef.featureNames = fliplr(r.featureNames);
verifyError(testCase, @() analyzeSensorAnomalies(zeros(1,6),badRef), 'SensorAnomaly:InvalidReference');
end

function testLoaderMissingInvalidAndValidArtifact(testCase)
folder = matlab.unittest.fixtures.TemporaryFolderFixture; testCase.applyFixture(folder);
missing = fullfile(folder.Folder,'missing.mat');
verifyError(testCase, @() loadSensorReferenceRanges(missing), 'SensorAnomaly:MissingArtifact');
artifact = fullfile(folder.Folder,'bad.mat'); junk = 1; save(artifact,'junk');
verifyError(testCase, @() loadSensorReferenceRanges(artifact), 'SensorAnomaly:InvalidArtifact');
reference = fixtureReference(); save(artifact,'reference'); loaded = loadSensorReferenceRanges(artifact);
verifyEqual(testCase, loaded, reference);
reference.lowerBoundary(1) = NaN; save(artifact,'reference');
verifyError(testCase, @() loadSensorReferenceRanges(artifact), 'SensorAnomaly:InvalidBoundaries');
end

function testDeterministicCsvIndependentInferenceAndModelIntegrity(testCase)
d = testCase.TestData; reference = fixtureReference();
folder = matlab.unittest.fixtures.TemporaryFolderFixture; testCase.applyFixture(folder);
artifact = fullfile(folder.Folder,'ref.mat'); save(artifact,'reference');
original = pwd; testCase.addTeardown(@() cd(original)); cd(folder.Folder);
verifyFalse(testCase, isfile('train.csv')); verifyFalse(testCase, isfile('test.csv'));
x = [5 15 25 35 45 55];
first = analyzeSensorAnomalies(x, loadSensorReferenceRanges(artifact));
verifyEqual(testCase, analyzeSensorAnomalies(x, loadSensorReferenceRanges(artifact)), first);
verifyEqual(testCase, sha256File(d.modelPath), '03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA');
end

function r = fixtureReference()
features = engineSchema;
r = struct('schemaVersion',1,'featureNames',{features},'trainingRowCount',15628, ...
    'sourceDataset','Fixture training data','percentileSettings',struct('lowerPercentile',5,'upperPercentile',95), ...
    'lowerBoundary',[1 11 21 31 41 51],'upperBoundary',[9 19 29 39 49 59], ...
    'statistics',struct('minimum',zeros(1,6),'maximum',ones(1,6),'mean',zeros(1,6), ...
        'standardDeviation',ones(1,6),'median',zeros(1,6),'percentile5',[1 11 21 31 41 51], ...
        'percentile95',[9 19 29 39 49 59]), ...
    'matlabVersion',version,'sourceTrainingCsvSha256',repmat('a',1,64));
end

function hash = sha256File(filename)
fid = fopen(filename,'rb'); cleanup = onCleanup(@() fclose(fid));
bytes = fread(fid,Inf,'*uint8'); md = java.security.MessageDigest.getInstance('SHA-256'); md.update(typecast(bytes,'int8'));
hash = upper(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
