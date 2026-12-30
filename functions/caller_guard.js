/**
 * TAG-323: who may never use the reps' and the portals' callables.
 *
 * A person's account is not a rep's phone. The branch marketing user reads
 * through marketingView only, and a person who has signed in but not opened a
 * company yet (personId, no role) reads nothing at all. A person working for a
 * company (role partner) goes on to that callable's own company conditions.
 */
const { HttpsError } = require("firebase-functions/v2/https");

function refusePeople(auth) {
  const token = (auth && auth.token) || {};
  if (token.role === "marketing" || (token.personId && token.role !== "partner")) {
    throw new HttpsError("permission-denied", "This account cannot use this action.", { reason: "account_not_allowed" });
  }
}

/** [handler] behind refusePeople. */
const notForPeople = (handler) => (request) => {
  refusePeople(request.auth);
  return handler(request);
};

module.exports = { refusePeople, notForPeople };
