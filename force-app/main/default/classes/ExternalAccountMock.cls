/**
 * HttpCalloutMock for ExternalAccountService tests.
 * Returns a synthetic external ID; never calls a real endpoint.
 */
@IsTest
public class ExternalAccountMock implements HttpCalloutMock {
    public Integer statusCode = 200;
    public String externalId = 'EXT-1001';

    public HttpResponse respond(HttpRequest req) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(statusCode);
        res.setHeader('Content-Type', 'application/json');
        res.setBody(JSON.serialize(new Map<String, Object>{ 'externalId' => externalId }));
        return res;
    }
}
